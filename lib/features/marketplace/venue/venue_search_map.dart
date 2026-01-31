import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:spectraven/common/widgets/custom_info_window.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/venue_model.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_places_flutter/google_places_flutter.dart';
import 'dart:ui' as ui;

part 'venue_search_map_mixin.dart';

class VenueSearchMap extends StatefulWidget {
  final GlobalKey<NavigatorState> navKey;
  const VenueSearchMap({super.key, required this.navKey});
  @override
  _VenueSearchMapState createState() => _VenueSearchMapState();
}

class _VenueSearchMapState extends State<VenueSearchMap>
    with VenueSearchMapMixin {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
        stream: venueStream,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return Container();
          }
          final venues = <VenueModel>[];
          for (var doc in snapshot.data!.docs) {
            venues.add(
                VenueModel.fromMap(doc.data() as Map<String, dynamic>, doc.id));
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
                markers: _createMarkers(venues),
              ),
              CustomInfoWindow(
                controller: customInfoWindowController,
                height: 252,
                width: 300,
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
                              print('----------deatil');
                              print(prediction);
                              await mapController!.animateCamera(
                                  CameraUpdate.newLatLng(LatLng(
                                      double.parse(prediction.lat!),
                                      double.parse(prediction.lng!))));
                            },
                            seperatedBuilder: const Divider(),
                            itemClick: (postalCodeResponse) {
                              print('----------itemclick');
                              print(postalCodeResponse);
                            },
                            isLatLngRequired: true,
                            containerHorizontalPadding: 15,
                            boxDecoration: BoxDecoration(
                                color: Colors.black,
                                borderRadius: BorderRadius.circular(12.0)),
                            inputDecoration: const InputDecoration(
                                hintText: 'Search by location',
                                hintStyle: TextStyle(color: Colors.white54),
                                border: InputBorder.none),
                            textEditingController: placeController,
                            textStyle: const TextStyle(
                                color: Color(0xffD3D7DA),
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
        });
  }
}
