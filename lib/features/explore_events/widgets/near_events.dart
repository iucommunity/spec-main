import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/widgets/PaginatedFirestoreListHorizontal.dart';
import 'package:spectraven/common/widgets/full_image_event_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:flutter/material.dart';

class NearEvents extends StatefulWidget {
  const NearEvents({super.key});

  @override
  _NearEventsState createState() => _NearEventsState();
}

class _NearEventsState extends State<NearEvents> {
  String _selectedEventCategory = "Live Music & Concerts";

  final List<String> _labels = [
    "Live Music & Concerts",
    'Sports & Fitness',
    'Arts & Exhibitions',
    'Food & Drink Festivals',
    'Workshops & Networking'
  ];

  Query _buildQuery() {
    double userLocationLatitude = AuthService.meDetail!.latitude;
    double userLocationLongitude = AuthService.meDetail!.longitude;
    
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
      Text(
        'Events Near You',
        style: TextStyles.h3,
      ),
      const SizedBox(height: 10),
      SizedBox(
          height: 50,
          child: ListView.builder(
              shrinkWrap: true,
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              itemCount: _labels.length,
              itemBuilder: (context, index) {
                return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedEventCategory = _labels[index];
                      });
                    },
                    child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 5, horizontal: 3),
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          decoration: BoxDecoration(
                            color: _selectedEventCategory == _labels[index]
                                ? ColorConstants.primaryBlue
                                : Colors.transparent,
                            border: BoxBorder.all(color: ColorConstants.primaryBlue),
                            borderRadius: BorderRadius.circular(12.0),
                          ),
                          child: Text(
                            _labels[index],
                            style: TextStyles.h5.copyWith(
                                color: _selectedEventCategory == _labels[index]
                                    ? Colors.white
                                    : ColorConstants.primaryBlue),
                          ),
                        )));
              })),
      const SizedBox(height: 12),
      PaginatedFirestoreListHorizontal<EventModel>(
        key: ValueKey(_selectedEventCategory),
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
          context.push('/browse_event/${event.id}');
        },
        child: FullImageEventWidget(event: event));
  }
}
