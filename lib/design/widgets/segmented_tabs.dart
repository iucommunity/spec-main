import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

/// Pill-style segmented tab control.
///
/// Selected tab uses blue gradient + glow; unselected tabs are muted.
class SegmentedTabs extends StatelessWidget {
  final List<String> tabs;
  final int currentIndex;
  final ValueChanged<int> onTabSelected;

  const SegmentedTabs({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: AppRadii.pillBorder,
        border: Border.all(color: AppColors.glassBorderSubtle),
      ),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final isSelected = i == currentIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => onTabSelected(i),
              child: AnimatedContainer(
                duration: AppDurations.fast,
                curve: AppCurves.standard,
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                decoration: BoxDecoration(
                  gradient: isSelected ? AppGradients.primary : null,
                  borderRadius: AppRadii.pillBorder,
                  boxShadow: isSelected ? AppEffects.glowShadow : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  tabs[i],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? AppColors.textOnPrimary
                        : AppColors.textMuted,
                    letterSpacing: 0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
