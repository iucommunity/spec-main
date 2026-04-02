import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:spectraven/common/helpers/map_marker_helper.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/explore_events/widgets/event_item.dart';

class EventSearchMap extends StatefulWidget {
  const EventSearchMap({super.key});

  @override
  State<EventSearchMap> createState() => _EventSearchMapState();
}

class _EventSearchMapState extends State<EventSearchMap> {
  GoogleMapController? _mapController;
  BitmapDescriptor? _filledIcon;
  BitmapDescriptor? _outlineIcon;
  BitmapDescriptor? _userIcon;
  String? _selectedEventId;
  EventModel? _selectedEvent;

  late final LatLng _initialPosition;
  List<EventModel> _events = [];

  final Map<String, BitmapDescriptor> _imageMarkers = {};
  final Map<String, BitmapDescriptor> _imageMarkersSelected = {};

  @override
  void initState() {
    super.initState();
    final lat = AuthService.meDetail?.latitude ?? 32.715736;
    final lon = AuthService.meDetail?.longitude ?? -117.161087;
    _initialPosition = LatLng(lat, lon);
    _loadMarkerIcons();
    _fetchEvents();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _loadMarkerIcons() async {
    final results = await Future.wait([
      MapMarkerHelper.filledPin(),
      MapMarkerHelper.outlinePin(),
      MapMarkerHelper.userLocationPin(AuthService.meDetail?.avatarUrl),
    ]);
    _filledIcon = results[0];
    _outlineIcon = results[1];
    _userIcon = results[2];
    if (mounted) setState(() {});
  }

  Future<void> _fetchEvents() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('events')
        .where('visibility', isEqualTo: 'public')
        .where('status', isEqualTo: 'editable')
        .orderBy('start')
        .limit(100)
        .get();

    final events = snapshot.docs
        .map((doc) => EventModel.fromMap(doc.data(), doc.id))
        .where((e) => e.latitude != null && e.longitude != null)
        .toList();

    if (mounted) {
      setState(() {
        _events = events;
        if (_events.isNotEmpty && _selectedEvent == null) {
          _events.sort((a, b) => _distance(a).compareTo(_distance(b)));
          _selectedEvent = _events.first;
          _selectedEventId = _events.first.id;
        }
      });
      _loadImageMarkers();
    }
  }

  Future<void> _loadImageMarkers() async {
    for (final event in _events) {
      if (event.imageUrls.isNotEmpty) {
        final url = event.imageUrls.first;
        final markers = await Future.wait([
          MapMarkerHelper.imagePin(url, selected: false),
          MapMarkerHelper.imagePin(url, selected: true),
        ]);
        _imageMarkers[event.id] = markers[0];
        _imageMarkersSelected[event.id] = markers[1];
      }
    }
    if (mounted) setState(() {});
  }

  double _distance(EventModel e) {
    final dx = (e.latitude ?? 0) - _initialPosition.latitude;
    final dy = (e.longitude ?? 0) - _initialPosition.longitude;
    return dx * dx + dy * dy;
  }

  Set<Marker> _buildMarkers() {
    final markers = _events.map((event) {
      final isSelected = _selectedEventId == event.id;

      BitmapDescriptor icon;
      if (isSelected && _imageMarkersSelected.containsKey(event.id)) {
        icon = _imageMarkersSelected[event.id]!;
      } else if (!isSelected && _imageMarkers.containsKey(event.id)) {
        icon = _imageMarkers[event.id]!;
      } else {
        icon = isSelected
            ? (_filledIcon ?? BitmapDescriptor.defaultMarker)
            : (_outlineIcon ?? BitmapDescriptor.defaultMarker);
      }

      return Marker(
        markerId: MarkerId(event.id),
        position: LatLng(event.latitude!, event.longitude!),
        icon: icon,
        onTap: () {
          setState(() {
            _selectedEventId = event.id;
            _selectedEvent = event;
          });
          _mapController?.animateCamera(
            CameraUpdate.newLatLng(LatLng(event.latitude!, event.longitude!)),
          );
        },
      );
    }).toSet();

    if (_userIcon != null) {
      markers.add(Marker(
        markerId: const MarkerId('_user_location'),
        position: _initialPosition,
        icon: _userIcon!,
        zIndexInt: 999,
      ));
    }

    return markers;
  }

  Future<void> _setMapStyle() async {
    final style = await rootBundle.loadString('assets/map_style.json');
    _mapController?.setMapStyle(style);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = screenWidth * 3 / 4;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          GoogleMap(
            onMapCreated: (controller) {
              _mapController = controller;
              _setMapStyle();
            },
            initialCameraPosition: CameraPosition(
              target: _initialPosition,
              zoom: 10.0,
            ),
            markers: _buildMarkers(),
            mapToolbarEnabled: false,
            zoomControlsEnabled: false,
            myLocationButtonEnabled: false,
            onTap: (_) => setState(() {
              _selectedEventId = null;
              _selectedEvent = null;
            }),
          ),

          // Back button
          Positioned(
            top: 12.0 + MediaQuery.of(context).padding.top,
            left: 8,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: AppColors.textSecondary, size: 22),
            ),
          ),

          // Event card using EventUIItem style
          if (_selectedEvent != null)
            Positioned(
              bottom: 8 + MediaQuery.of(context).padding.bottom,
              left: (screenWidth - cardWidth) / 2,
              width: cardWidth,
              child: EventUIItem(event: _selectedEvent!),
            ),
        ],
      ),
    );
  }
}
