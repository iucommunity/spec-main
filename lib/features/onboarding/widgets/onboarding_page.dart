import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:spectraven/design/design_system.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({
    super.key,
    required this.imagePath,
    required this.title,
    required this.description,
    required this.totalPages,
    required this.index,
    required this.onNext,
    required this.onSkip,
  });

  final String imagePath;
  final String title;
  final String description;
  final int totalPages;
  final int index;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final imageHeight = screenHeight * 0.58;

    return Stack(
      fit: StackFit.expand,
      children: [
        // ── Background image ──
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: imageHeight,
          child: Image.asset(
            imagePath,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
        ),

        // ── App logo (top center) ──
        Positioned(
          top: 60,
          left: 0,
          right: 0,
          child: Center(
            child: SvgPicture.asset(
              'assets/images/spectra.svg',
              height: 50,
              width: 50,
            ),
          ),
        ),

        // ── Gradient scrim for smooth image-to-panel transition ──
        Positioned(
          top: imageHeight - 120,
          left: 0,
          right: 0,
          height: 120,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  AppColors.backgroundDeep,
                ],
              ),
            ),
          ),
        ),

        // ── Bottom content panel ──
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.backgroundDeep,
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Title ──
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.2,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── Description ──
                    Text(
                      description,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 36),

                    // ── Page indicators ──
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(totalPages, (i) {
                        final isActive = i == index;
                        return AnimatedContainer(
                          duration: AppDurations.normal,
                          curve: AppCurves.standard,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: isActive ? 28 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.primary
                                : AppColors.textMuted.withValues(alpha: 0.3),
                            borderRadius: AppRadii.pillBorder,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 32),

                    // ── Action buttons ──
                    Row(
                      children: [
                        // Skip button
                        GestureDetector(
                          onTap: onSkip,
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                            child: Text(
                              'Skip',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),

                        // Next / Get Started button
                        GestureDetector(
                          onTap: onNext,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              gradient: AppGradients.primary,
                              borderRadius: AppRadii.pillBorder,
                              boxShadow: AppEffects.glowShadow,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  index == totalPages - 1
                                      ? 'Get Started'
                                      : 'Next',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textOnPrimary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  index == totalPages - 1
                                      ? Icons.arrow_forward_rounded
                                      : Icons.arrow_forward_ios_rounded,
                                  color: AppColors.textOnPrimary,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
