import 'package:flutter/material.dart';
import 'package:spectraven/design/widgets/segmented_tabs.dart';

/// Drop-in replacement that delegates to the design system [SegmentedTabs].
/// Keeps the same public API so callers don't need to change.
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
    return SegmentedTabs(
      tabs: tabs,
      currentIndex: currentIndex,
      onTabSelected: onTabSelected,
    );
  }
}
