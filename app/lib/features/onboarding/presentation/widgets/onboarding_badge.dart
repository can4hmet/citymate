import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:flutter/material.dart';

/// The circular icon mark every onboarding page opens with: the signature
/// gradient as a soft glow behind a glass-like ring, with the page's own
/// icon centred in it. One shape, reused six times, so the flow reads as
/// one system rather than six differently-illustrated screens.
class OnboardingBadge extends StatelessWidget {
  const OnboardingBadge({required this.icon, super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      height: 132,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 132,
            height: 132,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppGradients.glow,
            ),
          ),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppGradients.diagonal,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1.5,
              ),
            ),
            child: Icon(icon, size: 40, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
