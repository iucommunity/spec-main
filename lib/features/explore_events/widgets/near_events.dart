import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/widgets/PaginatedFirestoreListHorizontal.dart';
import 'package:spectraven/common/widgets/full_image_event_widget.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/glass_chips.dart';

class NearEvents extends StatefulWidget {
  const NearEvents({super.key});

  @override
  _NearEventsState createState() => _NearEventsState();
}

class _NearEventsState extends State<NearEvents> {
  int _selectedIndex = 0;

  // Display labels shown in the chips UI
  final List<String> _labels = [
    'Music & Concerts',
    'Sports & Fitness',
    'Arts & Exhibitions',
    'Food & Drink',
    'Workshops & Networking',
  ];

  Query _buildQuery() {
    double userLocationLatitude = AuthService.meDetail?.latitude ?? 0;
    double userLocationLongitude = AuthService.meDetail?.longitude ?? 0;

    // Default radius of 25 miles for near events
    double radiusInMiles = 25;
    double radiusInDegrees = radiusInMiles / 69;
    double latMin = userLocationLatitude - radiusInDegrees;
    double latMax = userLocationLatitude + radiusInDegrees;
    double lonMin = userLocationLongitude -
        (radiusInDegrees / cos(userLocationLatitude * pi / 180));
    double lonMax = userLocationLongitude +
        (radiusInDegrees / cos(userLocationLatitude * pi / 180));

    Query query = FirebaseFirestore.instance
        .collection('events')
        .where('visibility', isEqualTo: "public")
        .where('status', isEqualTo: 'editable')
        .where('category', isEqualTo: _labels[_selectedIndex])
        .where('latitude', isGreaterThanOrEqualTo: latMin)
        .where('latitude', isLessThanOrEqualTo: latMax)
        .where('longitude', isGreaterThanOrEqualTo: lonMin)
        .where('longitude', isLessThanOrEqualTo: lonMax)
        .orderBy('start');

    return query;
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text(
        'Events Near You',
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      const SizedBox(height: 12),
      FilterChipsRow(
        labels: _labels,
        selectedIndex: _selectedIndex,
        onSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
      const SizedBox(height: 16),
      PaginatedFirestoreListHorizontal<EventModel>(
        key: ValueKey(_labels[_selectedIndex]),
        query: _buildQuery(),
        fromJson: (data, id) => EventModel.fromMap(data, id),
        noDataString: "No Nearby Events",
        pageSize: 10,
        separator: const SizedBox(width: 16),
        padding: EdgeInsets.zero,
        height: 200,
        itemBuilder: (event, index) {
          return _buildEventCard(event);
        },
      )
    ]);
  }

  Widget _buildEventCard(EventModel event) {
    return GestureDetector(
        onTap: () {
          context.push('/explore_events/${event.id}');
        },
        child: FullImageEventWidget(event: event));
  }
}
