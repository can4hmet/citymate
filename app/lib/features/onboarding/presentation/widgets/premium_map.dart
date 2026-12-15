import 'package:flutter/widgets.dart';

/// Reserve the same space before and after the coastal artwork decodes.
class PremiumMap extends StatelessWidget {
  const PremiumMap({super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 168 / 144,
        child: Image.asset(
          'assets/city/premium_coast.webp',
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
