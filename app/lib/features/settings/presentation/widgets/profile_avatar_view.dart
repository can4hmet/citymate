import 'dart:ui' as ui;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/domain/profile_avatar.dart';
import 'package:flutter/material.dart';

class ProfileAvatarView extends StatelessWidget {
  const ProfileAvatarView({
    required this.name,
    required this.avatar,
    this.onBrand = false,
    super.key,
  });

  final String name;
  final ProfileAvatar? avatar;
  final bool onBrand;

  @override
  Widget build(BuildContext context) {
    final text = name.trim();
    final initial = text.isEmpty
        ? '?'
        : text.characters.first.replaceFirst('i', 'İ').toUpperCase();
    final color = onBrand ? AppColors.onBrand : context.colors.textPrimary;
    final photo = avatar;
    final size = onBrand ? 58.0 : 72.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: onBrand
            ? color.withValues(alpha: 0.16)
            : context.colors.surfaceMuted,
        border: Border.all(
          color: onBrand
              ? color.withValues(alpha: 0.45)
              : context.colors.border,
          width: 1.5,
        ),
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
                  child: Text(
                    initial,
                    style: AppTextStyles.displayLarge.copyWith(
                      color: color,
                      fontSize: 24,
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
