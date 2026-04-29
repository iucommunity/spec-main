import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/widgets/full_image_event_widget.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:spectraven/design/widgets/glass_chips.dart';

/// Format filter applied to the events feed.
/// `all` = both online + offline, `offline` = is_online == false,
/// `online` = is_online == true.
enum EventFormatFilter { all, offline, online }

class NearEvents extends StatefulWidget {
  final EventFormatFilter formatFilter;
  const NearEvents({super.key, this.formatFilter = EventFormatFilter.all});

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

  late Future<List<EventModel>> _eventsFuture;

  @override
  void initState() {
    super.initState();
    _eventsFuture = _fetchNearbyEvents();
  }

  @override
  void didUpdateWidget(covariant NearEvents oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.formatFilter != widget.formatFilter) {
      setState(() {
        _eventsFuture = _fetchNearbyEvents();
      });
    }
  }

  double _distanceMiles(
      double lat1, double lon1, double lat2, double lon2) {
    const earthRadiusMiles = 3958.8;
    final dLat = (lat2 - lat1) * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) *
            cos(lat2 * pi / 180) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadiusMiles * c;
  }

  Future<List<EventModel>> _fetchNearbyEvents() async {
    final userLat = AuthService.meDetail?.latitude ?? 0;
    final userLon = AuthService.meDetail?.longitude ?? 0;
    final category = _labels[_selectedIndex];

    // Use the same indexed query with wide geo bounds to fetch all events,
    // then sort client-side by distance (smallest first).
    const wideLat = 90.0;
    const wideLon = 180.0;

    final snapshot = await FirebaseFirestore.instance
        .collection('events')
        .where('visibility', isEqualTo: 'public')
        .where('status', isEqualTo: 'editable')
        .where('category', isEqualTo: category)
        .where('latitude', isGreaterThanOrEqualTo: -wideLat)
        .where('latitude', isLessThanOrEqualTo: wideLat)
        .where('longitude', isGreaterThanOrEqualTo: -wideLon)
        .where('longitude', isLessThanOrEqualTo: wideLon)
        .orderBy('start')
        .limit(50)
        .get();

    var events = snapshot.docs
        .map((doc) => EventModel.fromMap(doc.data(), doc.id))
        .toList();

    // Apply format filter (All / Offline / Online).
    // Done client-side so we don't need an extra Firestore composite index.
    if (widget.formatFilter == EventFormatFilter.online) {
      events = events.where((e) => e.isOnline == true).toList();
    } else if (widget.formatFilter == EventFormatFilter.offline) {
      events = events.where((e) => e.isOnline == false).toList();
    }

    events.sort((a, b) {
      final distA = _distanceMiles(
          userLat, userLon, a.latitude ?? 0, a.longitude ?? 0);
      final distB = _distanceMiles(
          userLat, userLon, b.latitude ?? 0, b.longitude ?? 0);
      return distA.compareTo(distB);
    });

    return events;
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
            _eventsFuture = _fetchNearbyEvents();
          });
        },
      ),
      const SizedBox(height: 16),
      FutureBuilder<List<EventModel>>(
        key: ValueKey(_labels[_selectedIndex]),
        future: _eventsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 200,
              child: Center(child: LoadingOverlay()),
            );
          }

          final events = snapshot.data ?? [];
          if (events.isEmpty) {
            return const SizedBox(
              height: 200,
              child: Center(
                child: NoDataWidget(text: 'No Nearby Events'),
              ),
            );
          }

          return SizedBox(
            height: 200,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              separatorBuilder: (_, __) => const SizedBox(width: 16),
              itemCount: events.length,
              itemBuilder: (context, index) {
                return AnimatedListItem(
                  index: index,
                  axis: Axis.horizontal,
                  child: _buildEventCard(events[index]),
                );
              },
            ),
          );
        },
      ),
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
