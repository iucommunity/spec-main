import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:spectraven/common/helpers/map_marker_helper.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';

/// Generic map view for marketplace services (venues, caterings, decorations).
class ServiceSearchMap extends StatefulWidget {
  final String collection;
  final String routePrefix;
  final String title;

  const ServiceSearchMap({
    super.key,
    required this.collection,
    required this.routePrefix,
    required this.title,
  });

  @override
  State<ServiceSearchMap> createState() => _ServiceSearchMapState();
}

class _ServiceSearchMapState extends State<ServiceSearchMap> {
  GoogleMapController? _mapController;
  BitmapDescriptor? _filledIcon;
  BitmapDescriptor? _outlineIcon;
  BitmapDescriptor? _userIcon;
  String? _selectedId;
  Map<String, dynamic>? _selectedItem;

  late final LatLng _initialPosition;
  List<Map<String, dynamic>> _items = [];

  final Map<String, BitmapDescriptor> _imageMarkers = {};
  final Map<String, BitmapDescriptor> _imageMarkersSelected = {};

  @override
  void initState() {
    super.initState();
    final lat = AuthService.meDetail?.latitude ?? 32.715736;
    final lon = AuthService.meDetail?.longitude ?? -117.161087;
    _initialPosition = LatLng(lat, lon);
    _loadMarkerIcons();
    _fetchItems();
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

  Future<void> _fetchItems() async {
    final snapshot = await FirebaseFirestore.instance
        .collection(widget.collection)
        .limit(100)
        .get();

    final items = snapshot.docs.map((doc) {
      final data = doc.data();
      data['_id'] = doc.id;
      return data;
    }).where((d) {
      final lat = d['latitude'];
      final lon = d['longitude'];
      return lat != null && lon != null && lat is num && lon is num;
    }).toList();

    if (mounted) {
      setState(() {
        _items = items;
        if (_items.isNotEmpty && _selectedItem == null) {
          _items.sort((a, b) => _dist(a).compareTo(_dist(b)));
          _selectedItem = _items.first;
          _selectedId = _items.first['_id'];
        }
      });
      _loadImageMarkers();
    }
  }

  Future<void> _loadImageMarkers() async {
    for (final item in _items) {
      final id = item['_id'] as String;
      final images = item['image_urls'] as List<dynamic>? ??
          item['images'] as List<dynamic>? ??
          [];
      if (images.isNotEmpty) {
        final url = images.first as String;
        final markers = await Future.wait([
          MapMarkerHelper.imagePin(url, selected: false),
          MapMarkerHelper.imagePin(url, selected: true),
        ]);
        _imageMarkers[id] = markers[0];
        _imageMarkersSelected[id] = markers[1];
      }
    }
    if (mounted) setState(() {});
  }

  double _dist(Map<String, dynamic> item) {
    final dx = (item['latitude'] as num).toDouble() - _initialPosition.latitude;
    final dy =
        (item['longitude'] as num).toDouble() - _initialPosition.longitude;
    return dx * dx + dy * dy;
  }

  Set<Marker> _buildMarkers() {
    final markers = _items.map((item) {
      final id = item['_id'] as String;
      final isSelected = _selectedId == id;

      BitmapDescriptor icon;
      if (isSelected && _imageMarkersSelected.containsKey(id)) {
        icon = _imageMarkersSelected[id]!;
      } else if (!isSelected && _imageMarkers.containsKey(id)) {
        icon = _imageMarkers[id]!;
      } else {
        icon = isSelected
            ? (_filledIcon ?? BitmapDescriptor.defaultMarker)
            : (_outlineIcon ?? BitmapDescriptor.defaultMarker);
      }

      return Marker(
        markerId: MarkerId(id),
        position: LatLng(
          (item['latitude'] as num).toDouble(),
          (item['longitude'] as num).toDouble(),
        ),
        icon: icon,
        onTap: () {
          setState(() {
            _selectedId = id;
            _selectedItem = item;
          });
          _mapController?.animateCamera(
            CameraUpdate.newLatLng(LatLng(
              (item['latitude'] as num).toDouble(),
              (item['longitude'] as num).toDouble(),
            )),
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
              _selectedId = null;
              _selectedItem = null;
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

          // Bottom card — vertical layout, 2/3 width, centered
          if (_selectedItem != null)
            Positioned(
              bottom: 8 + MediaQuery.of(context).padding.bottom,
              left: (screenWidth - cardWidth) / 2,
              width: cardWidth,
              child: SizedBox(
                height: 200,
                child: _buildItemCard(_selectedItem!),
              ),
            ),
        ],
      ),
    );
  }

  String _priceLabel(Map<String, dynamic> item) {
    final fmt = NumberFormat.simpleCurrency(name: 'USD');
    final priceType = item['price_type'] as String? ?? '';
    final perPerson = (item['price_per_person'] as num?)?.toDouble();
    final perEvent = (item['price_per_event'] as num?)?.toDouble();
    if (priceType == 'perPerson' && perPerson != null) {
      return 'From ${fmt.format(perPerson)} / person';
    } else if (perEvent != null) {
      return 'From ${fmt.format(perEvent)} / event';
    }
    return '';
  }

  Widget _buildItemCard(Map<String, dynamic> item) {
    final id = item['_id'] as String;
    final title = item['title'] as String? ?? '';
    final images = item['image_urls'] as List<dynamic>? ??
        item['images'] as List<dynamic>? ??
        [];
    final imageUrl = images.isNotEmpty ? images.first as String : null;
    final address = item['full_address'] as String? ??
        item['address'] as String? ??
        '';
    final avgRating = (item['average_rating'] as num?)?.toDouble() ?? 0;
    final reviewCount = item['review_amount'] as int? ?? 0;
    final price = _priceLabel(item);

    return GestureDetector(
      onTap: () => context.push('${widget.routePrefix}/$id'),
      child: Stack(children: [
        Container(
          height: double.infinity,
          width: double.infinity,
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.glassBorder),
            color: AppColors.surface,
            image: imageUrl != null
                ? DecorationImage(
                    fit: BoxFit.cover,
                    image: CachedNetworkImageProvider(imageUrl))
                : null,
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
        ),
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.md),
              gradient: AppGradients.imageScrim,
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  )),
              if (address.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.7),
                    )),
              ],
              if (price.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(price,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.85),
                    )),
              ],
            ],
          ),
        ),
        if (avgRating > 0)
          Positioned(
            top: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.star_rounded,
                    color: Color(0xFFFFB800), size: 18),
                const SizedBox(width: 4),
                Text(avgRating.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    )),
                const SizedBox(width: 3),
                Text('($reviewCount)',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.7),
                    )),
              ]),
            ),
          ),
      ]),
    );
  }
}
