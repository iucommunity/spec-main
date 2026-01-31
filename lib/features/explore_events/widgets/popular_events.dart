import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/widgets/PaginatedFirestoreListHorizontal.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/features/explore_events/widgets/event_item.dart';
import 'package:flutter/material.dart';

class PopularEvents extends StatefulWidget {
  final VoidCallback onViewAll;
  const PopularEvents({super.key, required this.onViewAll});

  @override
  _PopularEventsState createState() => _PopularEventsState();
}

class _PopularEventsState extends State<PopularEvents> {
  final String _currentLocation = "SF Bay Area";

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
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(
                child: Text(
                    softWrap: true,
                    "Popular in $_currentLocation",
                    style: TextStyles.h3)),
            TextButton(
                onPressed: widget.onViewAll,
                child: const Text('View All',
                    style: TextStyle(
                        decoration: TextDecoration.underline,
                        fontWeight: FontWeight.w300)))
          ])),
      PaginatedFirestoreListHorizontal<EventModel>(
        query: _buildQuery(),
        fromJson: (data, id) => EventModel.fromMap(data, id),
        noDataString: "No Popular Events",
        pageSize: 10,
        separator: const SizedBox(width: 16),
        padding: EdgeInsets.all(8),
        height: 270,
        itemBuilder: (event, index) {
          return EventUIItem(event: event);
        },
      )
    ]);
  }
}
