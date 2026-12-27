import 'dart:convert';

import 'package:flutter/foundation.dart';

/// A missing edit leaves the photo untouched. A supplied null value removes it.
typedef AvatarEdit = ({ProfileAvatar? value});

/// Exactly one Base64 quartet per RGB8 pixel, with no file or metadata.
@immutable
final class ProfileAvatar {
  ProfileAvatar(this.encoded) {
    if (encoded.length != side * side * 4 || _invalid.hasMatch(encoded)) {
      throw const FormatException('avatar_rgb');
    }
  }

  static const side = 168;
  static final _invalid = RegExp('[^A-Za-z0-9+/]');
  final String encoded;

  Uint8List get rgba {
    final rgb = base64Decode(encoded);
    final bytes = Uint8List(side * side * 4);
    for (var i = 0, j = 0; i < rgb.length;) {
      bytes[j++] = rgb[i++];
      bytes[j++] = rgb[i++];
      bytes[j++] = rgb[i++];
      bytes[j++] = 255;
    }
    return bytes;
  }

  @override
  bool operator ==(Object other) =>
      other is ProfileAvatar && other.encoded == encoded;

  @override
  int get hashCode => encoded.hashCode;
}
