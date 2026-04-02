import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:spectraven/common/helpers/map_marker_helper.dart';
import 'package:spectraven/core/models/catering_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/marketplace/catering/catering_item.dart';

class CateringSearchMap extends StatefulWidget {
  final GlobalKey<NavigatorState> navKey;
  const CateringSearchMap({super.key, required this.navKey});
  @override
  State<CateringSearchMap> createState() => _CateringSearchMapState();
}

class _CateringSearchMapState extends State<CateringSearchMap> {
  GoogleMapController? _mapController;
  BitmapDescriptor? _filledIcon;
  BitmapDescriptor? _outlineIcon;
  BitmapDescriptor? _userIcon;
  String? _selectedId;
  CateringModel? _selectedCatering;

  late final LatLng _initialPosition;

  @override
  void initState() {
    super.initState();
    final lat = AuthService.meDetail?.latitude ?? 32.715736;
    final lon = AuthService.meDetail?.longitude ?? -117.161087;
    _initialPosition = LatLng(lat, lon);
    _loadMarkerIcons();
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

  Set<Marker> _createMarkers(List<CateringModel> caterings) {
    final markers = caterings.map((catering) {
      final isSelected = _selectedId == catering.id;
      return Marker(
        markerId: MarkerId(catering.id),
        position: LatLng(catering.latitude, catering.longitude),
        icon: isSelected
            ? (_filledIcon ?? BitmapDescriptor.defaultMarker)
            : (_outlineIcon ?? BitmapDescriptor.defaultMarker),
        onTap: () {
          setState(() {
            _selectedId = catering.id;
            _selectedCatering = catering;
          });
          _mapController?.animateCamera(
            CameraUpdate.newLatLng(
                LatLng(catering.latitude, catering.longitude)),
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

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('caterings').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Something went wrong'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final caterings = snapshot.data!.docs
            .map((doc) => CateringModel.fromMap(
                doc.data() as Map<String, dynamic>, doc.id))
            .toList();

        return Stack(
          children: [
            GoogleMap(
              onTap: (_) => setState(() {
                _selectedId = null;
                _selectedCatering = null;
              }),
              onMapCreated: (controller) {
                _mapController = controller;
                _setMapStyle();
              },
              initialCameraPosition: CameraPosition(
                target: _initialPosition,
                zoom: 10.0,
              ),
              mapToolbarEnabled: false,
              zoomControlsEnabled: false,
              myLocationButtonEnabled: false,
              markers: _createMarkers(caterings),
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

            // Bottom catering card
            if (_selectedCatering != null)
              Positioned(
                bottom: 8 + MediaQuery.of(context).padding.bottom,
                left: (screenWidth - cardWidth) / 2,
                width: cardWidth,
                child: CateringItem(
                  catering: _selectedCatering!,
                  onTap: () => context.push('/marketplace/caterings/${_selectedCatering!.id}'),
                ),
              ),
          ],
        );
      },
    );
  }
}
