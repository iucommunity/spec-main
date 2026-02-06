import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

/// Floating glass bottom navigation bar with selected glow.
class GlassBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<GlassNavItem> items;

  const GlassBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPadding > 0 ? bottomPadding : 12),
      child: ClipRRect(
        borderRadius: AppRadii.pillBorder,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: AppEffects.activeBlurSigma,
            sigmaY: AppEffects.activeBlurSigma,
          ),
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.glassFillLight,
              borderRadius: AppRadii.pillBorder,
              border: Border.all(color: AppColors.glassBorder),
              boxShadow: AppEffects.cardShadow,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(items.length, (i) {
                final item = items[i];
                // Skip the FAB placeholder (index 2).
                if (item.isSpacer) {
                  return const SizedBox(width: 56);
                }
                final isSelected = i == currentIndex;
                return _NavBarItem(
                  icon: item.icon,
                  label: item.label,
                  isSelected: isSelected,
                  onTap: () => onTap(i),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        height: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: AppDurations.fast,
              curve: AppCurves.standard,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isSelected ? AppGradients.primary : null,
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.4),
                          blurRadius: 12,
                          spreadRadius: 0,
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                icon,
                size: 22,
                color:
                    isSelected ? AppColors.textOnPrimary : AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color:
                    isSelected ? AppColors.textPrimary : AppColors.textMuted,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// Data class for a bottom nav item.
class GlassNavItem {
  final IconData icon;
  final String label;
  final bool isSpacer;

  const GlassNavItem({
    required this.icon,
    required this.label,
    this.isSpacer = false,
  });

  /// Creates a spacer entry for the centre FAB.
  const GlassNavItem.spacer()
      : icon = Icons.add,
        label = '',
        isSpacer = true;
}
