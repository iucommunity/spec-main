import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/explore_events/widgets/near_events.dart';
import 'package:spectraven/features/explore_events/widgets/popular_events.dart';

class ExploreEventsPage extends StatefulWidget {
  const ExploreEventsPage({super.key});

  @override
  _ExploreEventsPageState createState() => _ExploreEventsPageState();
}

class _ExploreEventsPageState extends State<ExploreEventsPage> {
  int _refreshKey = 0;
  EventFormatFilter _formatFilter = EventFormatFilter.all;

  Future<void> _handleRefresh() async {
    setState(() {
      _refreshKey++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator.adaptive(
        color: AppColors.primary,
        onRefresh: _handleRefresh,
        child: SingleChildScrollView(
          key: ValueKey(_refreshKey),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FormatFilterSelector(
                value: _formatFilter,
                onChanged: (next) {
                  if (next == _formatFilter) return;
                  setState(() => _formatFilter = next);
                },
              ),
              const SizedBox(height: 20),
              // Key on the filter so the entire subtree rebuilds when the
              // user switches between All / Offline / Online — this clears
              // any cached future inside NearEvents.
              NearEvents(
                key: ValueKey('near_${_formatFilter.name}'),
                formatFilter: _formatFilter,
              ),
              const SizedBox(height: 6),
              PopularEvents(
                key: ValueKey('popular_${_formatFilter.name}'),
                formatFilter: _formatFilter,
                onViewAll: () {
                  context.push('/explore_events/all');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Radio-style selector for All / Offline / Online — visually matches the
/// Offline/Online selector on the Create Event page.
class _FormatFilterSelector extends StatelessWidget {
  final EventFormatFilter value;
  final ValueChanged<EventFormatFilter> onChanged;

  const _FormatFilterSelector({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: _FormatFilterOption(
            label: 'All',
            selected: value == EventFormatFilter.all,
            onTap: () => onChanged(EventFormatFilter.all),
          ),
        ),
        Expanded(
          child: _FormatFilterOption(
            label: 'Offline',
            selected: value == EventFormatFilter.offline,
            onTap: () => onChanged(EventFormatFilter.offline),
          ),
        ),
        Expanded(
          child: _FormatFilterOption(
            label: 'Online',
            selected: value == EventFormatFilter.online,
            onTap: () => onChanged(EventFormatFilter.online),
          ),
        ),
      ],
    );
  }
}

class _FormatFilterOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FormatFilterOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.glassFill
              : AppColors.glassFill.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.glassBorder,
            width: selected ? 2 : 1,
          ),
        ),
        // Circle pinned to the far left, label pinned to the far right.
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.textMuted,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  : null,
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
