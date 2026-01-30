import 'package:flutter/material.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class SegmentedTab extends StatelessWidget {
  final List<String> tabs;
  final int currentIndex;
  final ValueChanged<int> onTabSelected;

  const SegmentedTab({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100),
        color: const Color(0x07000000),
      ),
      child: Row(
        children: List.generate(
          tabs.length,
          (index) => Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => onTabSelected(index),
              child: Container(
                alignment: Alignment.center,
                decoration: currentIndex == index
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(100),
                        color: Colors.white,
                      )
                    : null,
                padding: const EdgeInsets.all(10),
                child: Text(
                  tabs[index],
                  textAlign: TextAlign.center,
                  style: TextStyles.text.copyWith(
                    color: currentIndex == index
                        ? ColorConstants.primaryBlue
                        : const Color(0xFF9B9B9B),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
