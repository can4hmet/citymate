import 'dart:ui' as ui;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/domain/profile_avatar.dart';
import 'package:flutter/material.dart';

class ProfileAvatarView extends StatelessWidget {
  const ProfileAvatarView({
    required this.name,
    required this.avatar,
    this.size = 72,
    super.key,
  });

  final String name;
  final ProfileAvatar? avatar;
  final double size;

  @override
  Widget build(BuildContext context) {
    final text = name.trim();
    final initial = text.isEmpty
        ? '?'
        : text.characters.first.replaceFirst('i', 'İ').toUpperCase();
    final color = context.colors.textPrimary;
    final photo = avatar;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.colors.surfaceMuted,
        border: Border.all(color: context.colors.border),
      ),
      child: ClipOval(
        child: photo != null
            ? Semantics(
                image: true,
                label: 'Profil fotoğrafı',
                child: _Thumbnail(photo, key: ValueKey(photo)),
              )
            : ExcludeSemantics(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      initial,
                      style: AppTextStyles.body
                          .weighted(FontWeight.w800)
                          .copyWith(
                            color: color,
                            fontSize: size * .38,
                            height: 1,
                          ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Bypass the shared ImageCache so a private photo lives only as long as
/// its view. Each new photo gets its own state, even during a pending decode.
class _Thumbnail extends StatefulWidget {
  const _Thumbnail(this.photo, {required super.key});

  final ProfileAvatar photo;

  @override
  State<_Thumbnail> createState() => _ThumbnailState();
}

class _ThumbnailState extends State<_Thumbnail> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    ui.decodeImageFromPixels(
      widget.photo.rgba,
      ProfileAvatar.side,
      ProfileAvatar.side,
      ui.PixelFormat.rgba8888,
      (image) {
        if (!mounted) {
          image.dispose();
          return;
        }
        setState(() => _image = image);
      },
    );
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RawImage(image: _image, fit: BoxFit.cover);
}
