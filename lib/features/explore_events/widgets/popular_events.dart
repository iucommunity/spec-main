import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/widgets/PaginatedFirestoreListHorizontal.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/features/explore_events/widgets/event_item.dart';
import 'package:spectraven/features/explore_events/widgets/near_events.dart'
    show EventFormatFilter;
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

class PopularEvents extends StatefulWidget {
  final VoidCallback onViewAll;
  final EventFormatFilter formatFilter;
  const PopularEvents({
    super.key,
    required this.onViewAll,
    this.formatFilter = EventFormatFilter.all,
  });

  @override
  _PopularEventsState createState() => _PopularEventsState();
}

class _PopularEventsState extends State<PopularEvents> {
  // Always query without `is_online` so we don't need a composite index and
  // so events created before the field existed still appear. Filtering by
  // online/offline is done client-side in `_matchesFilter`.
  Query _buildQuery() {
    return FirebaseFirestore.instance
        .collection('events')
        .where('visibility', isEqualTo: "public")
        .where('status', isEqualTo: 'editable')
        .orderBy('start');
  }

  bool _matchesFilter(EventModel e) {
    switch (widget.formatFilter) {
      case EventFormatFilter.all:
        return true;
      case EventFormatFilter.online:
        return e.isOnline == true;
      case EventFormatFilter.offline:
        return e.isOnline == false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Expanded(
              child: Text(
                'For You',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            GestureDetector(
              onTap: widget.onViewAll,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'View All',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      // Rebuild the paginated list when the format filter changes so the
      // underlying query and filter are applied cleanly.
      PaginatedFirestoreListHorizontal<EventModel>(
        key: ValueKey(widget.formatFilter),
        query: _buildQuery(),
        fromJson: (data, id) => EventModel.fromMap(data, id),
        clientFilter: _matchesFilter,
        noDataString: "No Popular Events",
        pageSize: 10,
        separator: const SizedBox(width: 16),
        padding: const EdgeInsets.all(8),
        height: 310,
        itemBuilder: (event, index) {
          return EventUIItem(event: event);
        },
      )
    ]);
  }
}
