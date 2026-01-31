import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:spectraven/common/widgets/custom_info_window.dart';
import 'package:spectraven/core/models/catering_model.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:ui' as ui;
import 'package:google_places_flutter/google_places_flutter.dart';
part 'catering_search_map_mixin.dart';

class CustomRectClipper extends CustomClipper<Rect> {
  @override
  Rect getClip(Size size) {
    // Calculate the top position to start the 100-pixel clipping area
    double top = (size.height - 136) / 2;
    return Rect.fromLTWH(
        0, top, size.width, 136); // Clip 100 height from the middle
  }

  @override
  bool shouldReclip(CustomRectClipper oldClipper) {
    return false; // No need to reclip as the clipping area doesn't change
  }
}

class CateringSearchMap extends StatefulWidget {
  final GlobalKey<NavigatorState> navKey;
  const CateringSearchMap({super.key, required this.navKey});
  @override
  _CateringSearchMapState createState() => _CateringSearchMapState();
}

class _CateringSearchMapState extends State<CateringSearchMap>
    with CateringSearchMapMixin {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: cateringStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Something went wrong'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final caterings = <CateringModel>[];
        for (var doc in snapshot.data!.docs) {
          caterings.add(CateringModel.fromMap(
              doc.data() as Map<String, dynamic>, doc.id));
        }

        return Stack(
          children: [
            GoogleMap(
              onTap: (position) {
                customInfoWindowController.hideInfoWindow!();
              },
              onCameraMove: (position) {
                customInfoWindowController.onCameraMove!();
              },
              onMapCreated: (controller) {
                customInfoWindowController.googleMapController = controller;
                mapController = controller;
                _setMapStyle();
              },
              initialCameraPosition: CameraPosition(
                target: _initialPosition,
                zoom: 13.0,
              ),
              mapToolbarEnabled: false, // Disable map toolbar
              zoomControlsEnabled: false, // Disable zoom controls
              myLocationButtonEnabled: false, // Disable my location button
              markers: _createMarkers(caterings),
            ),
            CustomInfoWindow(
              controller: customInfoWindowController,
              height: 252,
              width: 358,
              offset: 10,
            ),
            Positioned(
              top: 40.0 + MediaQuery.of(context).padding.top,
              left: 5.0,
              right: 10.0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    iconSize: 24,
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Color(0xFF9BA2A6),
                    ),
                  ),
                  Expanded(
                      child: GooglePlaceAutoCompleteTextField(
                          getPlaceDetailWithLatLng: (prediction) async {
                            await mapController!.animateCamera(
                                CameraUpdate.newLatLng(LatLng(
                                    double.parse(prediction.lat!),
                                    double.parse(prediction.lng!))));
                          },
                          seperatedBuilder: const Divider(),
                          itemClick: (postalCodeResponse) {},
                          isLatLngRequired: true,
                          containerHorizontalPadding: 15,
                          boxDecoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.circular(12.0)),
                          inputDecoration: const InputDecoration(
                            hintText: 'Search by location',
                            hintStyle: TextStyle(color: Colors.white54),
                            border: InputBorder.none,
                          ),
                          textEditingController: placeController,
                          textStyle: const TextStyle(
                              color: Color(0xffD8D8D8),
                              fontSize: 16,
                              fontWeight: FontWeight.w400),
                          googleAPIKey: dotenv.env[
                              'GOOGLE_API_KEY_${Platform.isAndroid ? 'ANDROID' : 'IOS'}']!)),
                  IconButton(
                    icon: Image.asset("assets/icons/filter.png"),
                    onPressed: () {
                      // Handle filter button press
                    },
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
