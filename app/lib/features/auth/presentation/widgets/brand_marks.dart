import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The Google and Apple marks, from each owner's own artwork.
///
/// **Drawn approximations were the first attempt and they were wrong.**
/// Both companies publish exact sign-in assets and enforce them at review,
/// and an almost-right logo is worse than no logo: it is recognisably the
/// brand and recognisably not the brand's file. These are the real ones —
/// Google's sign-in G, and Apple's mark as a single path so it can take
/// the theme's own colour, which is what Apple's guidelines ask for on a
/// light or dark button.
class GoogleMark extends StatelessWidget {
  const GoogleMark({required this.size, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/brand/google.png',
    width: size,
    height: size,
    fit: BoxFit.contain,
    // The four colours *are* the mark; it never takes a theme colour.
    semanticLabel: 'Google',
  );
}

/// Apple's mark, tinted, because its guidelines call for one flat colour
/// that contrasts with the button it sits on.
class AppleMark extends StatelessWidget {
  const AppleMark({required this.size, required this.color, super.key});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/brand/apple.svg',
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    semanticsLabel: 'Apple',
  );
}
