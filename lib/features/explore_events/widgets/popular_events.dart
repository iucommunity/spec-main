import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/widgets/PaginatedFirestoreListHorizontal.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/features/explore_events/widgets/event_item.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

class PopularEvents extends StatefulWidget {
  final VoidCallback onViewAll;
  const PopularEvents({super.key, required this.onViewAll});

  @override
  _PopularEventsState createState() => _PopularEventsState();
}

class _PopularEventsState extends State<PopularEvents> {
  String _currentLocation = "SF Bay Area";

  Query _buildQuery() {
    return FirebaseFirestore.instance
        .collection('events')
        .where('visibility', isEqualTo: "public")
        .where('status', isEqualTo: 'editable')
        .orderBy('start');
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                softWrap: true,
                "Popular in $_currentLocation",
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            GestureDetector(
              onTap: widget.onViewAll,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.glassFill,
                  borderRadius: AppRadii.pillBorder,
                  border:
                      Border.all(color: AppColors.glassBorder),
                ),
                child: const Text(
                  'View All',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      PaginatedFirestoreListHorizontal<EventModel>(
        query: _buildQuery(),
        fromJson: (data, id) => EventModel.fromMap(data, id),
        noDataString: "No Popular Events",
        pageSize: 10,
        separator: const SizedBox(width: 16),
        padding: const EdgeInsets.all(8),
        height: 270,
        itemBuilder: (event, index) {
          return EventUIItem(event: event);
        },
      )
    ]);
  }
}
