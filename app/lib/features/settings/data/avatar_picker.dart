import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:citymate/features/auth/domain/profile_avatar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

enum AvatarPickerFailure implements Exception { denied, tooLarge, invalid }

// A lost Android activity also loses the editing session. Never restore an
// unbound photo on the next sign-in or persist the path from the picker.
final avatarPickerProvider = Provider<Future<ProfileAvatar?> Function()>(
  (_) => () async {
    final XFile? file;
    try {
      file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
    } on PlatformException catch (error) {
      if (error.code == 'photo_access_denied' ||
          error.code == 'photo_access_restricted') {
        throw AvatarPickerFailure.denied;
      }
      rethrow;
    }
    if (file == null) return null;
    return preparePickedAvatar(
      file,
      platform: defaultTargetPlatform,
      // Android's systemTemp can point to code_cache. On iOS the plugin
      // writes to NSTemporaryDirectory, not path_provider's NSCachesDirectory.
      temporaryDirectory: Platform.isAndroid
          ? getTemporaryDirectory
          : () async => Directory.systemTemp,
    );
  },
);

// image_picker_android FileUtils and image_picker_ios FLTImagePickerPhotoAssetUtil.
// Ignore unrecognized paths if the OS or plugin changes its naming scheme.
final _androidCopy = RegExp(
  r'^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}/[^/]+$',
);
final _iosCopy = RegExp(
  '^image_picker_[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}'
  r'(?:-[0-9]+-[a-f0-9]{16})?\.(?:jpg|png|gif)$',
  caseSensitive: false,
);

/// Cleanup belongs to the picker, never to the general-purpose image decoder.
Future<ProfileAvatar> preparePickedAvatar(
  XFile file, {
  required TargetPlatform platform,
  required Future<Directory> Function() temporaryDirectory,
}) async {
  try {
    return await prepareAvatar(file);
  } finally {
    try {
      final root = await temporaryDirectory();
      final prefix = root.uri.toFilePath();
      final pattern = switch (platform) {
        TargetPlatform.android => _androidCopy,
        TargetPlatform.iOS => _iosCopy,
        _ => null,
      };
      final path = file.path;
      final copy = File(path);
      if (pattern != null &&
          path.startsWith(prefix) &&
          pattern.hasMatch(path.substring(prefix.length)) &&
          FileSystemEntity.typeSync(root.path, followLinks: false) ==
              FileSystemEntityType.directory &&
          FileSystemEntity.typeSync(copy.parent.path, followLinks: false) ==
              FileSystemEntityType.directory &&
          FileSystemEntity.typeSync(path, followLinks: false) ==
              FileSystemEntityType.file) {
        await copy.delete();
      }
    } on Object {
      // Best effort. Never log local paths or mask a decode failure.
    }
  }
}

/// Decode only a supported still image. Check dimensions before requesting
/// pixels and downsample in the native decoder, including for panoramas.
Future<ProfileAvatar> prepareAvatar(XFile file) async {
  const maxBytes = 12 * 1024 * 1024;
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? source;
  ui.Codec? codec;
  ui.Image? frame;
  try {
    final length = await file.length();
    if (length > maxBytes) throw AvatarPickerFailure.tooLarge;
    if (length < 1) throw AvatarPickerFailure.invalid;
    buffer = await ui.ImmutableBuffer.fromUint8List(await file.readAsBytes());
    source = await ui.ImageDescriptor.encoded(buffer);
    final short = math.min(source.width, source.height);
    final long = math.max(source.width, source.height);
    if (long > 10000 || short * long > 50000000) {
      throw AvatarPickerFailure.tooLarge;
    }
    final scale = math.min(
      1,
      math.min(ProfileAvatar.side / short, 1024 / long),
    );
    codec = await source.instantiateCodec(
      targetWidth: math.max(1, (source.width * scale).round()),
      targetHeight: math.max(1, (source.height * scale).round()),
    );
    if (codec.frameCount != 1) throw AvatarPickerFailure.invalid;
    frame = (await codec.getNextFrame()).image;
    return await _thumbnail(frame);
  } on AvatarPickerFailure {
    rethrow;
  } on Object {
    throw AvatarPickerFailure.invalid;
  } finally {
    frame?.dispose();
    codec?.dispose();
    source?.dispose();
    buffer?.dispose();
  }
}

Future<ProfileAvatar> _thumbnail(ui.Image image) async {
  const side = ProfileAvatar.side;
  final crop = math.min(image.width, image.height).toDouble();
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImageRect(
    image,
    ui.Rect.fromLTWH(
      (image.width - crop) / 2,
      (image.height - crop) / 2,
      crop,
      crop,
    ),
    ui.Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()),
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
  final picture = recorder.endRecording();
  ui.Image? thumbnail;
  try {
    thumbnail = await picture.toImage(side, side);
    final data = await thumbnail.toByteData();
    if (data == null) throw AvatarPickerFailure.invalid;
    // rawRgba uses premultiplied alpha. Composite on white before dropping A.
    final rgba = Uint8List.sublistView(data);
    final rgb = Uint8List(side * side * 3);
    for (var i = 0, j = 0; i < rgba.length; i += 4) {
      final white = 255 - rgba[i + 3];
      rgb[j++] = rgba[i] + white;
      rgb[j++] = rgba[i + 1] + white;
      rgb[j++] = rgba[i + 2] + white;
    }
    return ProfileAvatar(base64Encode(rgb));
  } finally {
    thumbnail?.dispose();
    picture.dispose();
  }
}
