import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:citymate/features/auth/domain/profile_avatar.dart';
import 'package:citymate/features/settings/data/avatar_picker.dart';
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'cleanup targets only private picker copies, including invalid input',
    () async {
      const uuid = '689BBFCC-C899-41EE-A7CA-99F3E100A612';
      const iosName = 'image_picker_$uuid-950-000000000B0EAF3D.jpg';
      final sandbox = await Directory.systemTemp.createTemp('avatar-test');
      addTearDown(() => sandbox.delete(recursive: true));
      final cache = await Directory('${sandbox.path}/cache').create();
      final folder = await Directory(
        '${cache.path}/${uuid.toLowerCase()}',
      ).create();
      final original = await File(
        '${sandbox.path}/$iosName',
      ).writeAsString('original');
      final copy = await File(
        '${folder.path}/image.jpg',
      ).writeAsString('broken');
      final ios = await File('${cache.path}/$iosName').writeAsString('broken');
      final unrelated = await File(
        '${cache.path}/image_picker_notes.jpg',
      ).writeAsString('safe');
      final link = await Link('${folder.path}/link.jpg').create(original.path);
      final symlink = await Link(
        '${cache.path}/3aeebfcc-cc12-40ee-ab12-abcdef012345',
      ).create(sandbox.path);
      Future<void> process(String path, TargetPlatform platform) => expectLater(
        preparePickedAvatar(
          XFile(path),
          platform: platform,
          temporaryDirectory: () async => cache,
        ),
        throwsA(AvatarPickerFailure.invalid),
      );

      await process(copy.path, TargetPlatform.iOS);
      await process(ios.path, TargetPlatform.android);
      expect(copy.existsSync(), isTrue);
      expect(ios.existsSync(), isTrue);
      await process(copy.path, TargetPlatform.android);
      await process(ios.path, TargetPlatform.iOS);
      expect(copy.existsSync(), isFalse);
      expect(ios.existsSync(), isFalse);

      await process(original.path, TargetPlatform.iOS);
      await process(unrelated.path, TargetPlatform.iOS);
      await process(link.path, TargetPlatform.android);
      await process('${symlink.path}/$iosName', TargetPlatform.android);
      await process('${folder.path}/../../$iosName', TargetPlatform.android);
      expect(await link.exists(), isTrue);
      expect(await unrelated.readAsString(), 'safe');
      expect(await original.readAsString(), 'original');
    },
  );

  test('accepts only a square RGB8 thumbnail in standard Base64', () {
    final data = 'A' * 112896;
    for (final bad in [
      '',
      'A',
      data.substring(4),
      '-${data.substring(1)}',
      '${data.substring(1)}=',
      '$data\n',
    ]) {
      expect(() => ProfileAvatar(bad), throwsFormatException);
    }
    final avatar = ProfileAvatar(data);
    expect(avatar, ProfileAvatar(data));
    expect(avatar.toString(), isNot(contains('AAAA')));
    expect(avatar.rgba.length, 168 * 168 * 4);
    expect(avatar.rgba.take(4), [0, 0, 0, 255]);
  });

  test(
    'center crops, flattens transparency and keeps RGB channel order',
    () async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      final paint = ui.Paint()..color = const ui.Color(0xFF123456);
      // Only the top half of the centered square is opaque.
      canvas.drawRect(const ui.Rect.fromLTWH(336, 0, 336, 168), paint);
      final picture = recorder.endRecording();
      final image = await picture.toImage(1008, 336);
      picture.dispose();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final photo = await prepareAvatar(
        XFile.fromData(png!.buffer.asUint8List()),
      );
      final rgb = base64Decode(photo.encoded);
      expect(rgb, hasLength(84672));
      expect(rgb.sublist(0, 3), [18, 52, 86]);
      expect(rgb.sublist(167 * 3, 168 * 3), [18, 52, 86]);
      expect(rgb.sublist(rgb.length - 3), [255, 255, 255]);
      expect(photo.rgba.take(4), [18, 52, 86, 255]);
    },
  );

  test('a tiny file with excessive dimensions is rejected', () async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src);
    final picture = recorder.endRecording();
    final image = await picture.toImage(10001, 1);
    picture.dispose();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    await expectLater(
      prepareAvatar(XFile.fromData(png!.buffer.asUint8List())),
      throwsA(AvatarPickerFailure.tooLarge),
    );
  });

  test(
    'empty, broken and oversized files are rejected before saving',
    () async {
      for (final size in [0, 42, 12 * 1024 * 1024 + 1]) {
        await expectLater(
          prepareAvatar(XFile.fromData(Uint8List(size))),
          throwsA(
            size > 42
                ? AvatarPickerFailure.tooLarge
                : AvatarPickerFailure.invalid,
          ),
        );
      }
    },
  );
}
