import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_places_flutter/google_places_flutter.dart';
import 'package:google_places_flutter/model/prediction.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class LocationSearchBar extends StatefulWidget {
  final Function(String)? onLocationSelected;

  const LocationSearchBar({Key? key, this.onLocationSelected})
      : super(key: key);

  @override
  _LocationSearchBarState createState() => _LocationSearchBarState();
}

class _LocationSearchBarState extends State<LocationSearchBar> {
  final TextEditingController _locationController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: GooglePlaceAutoCompleteTextField(
          textEditingController: _locationController,
          googleAPIKey: dotenv
              .env['GOOGLE_API_KEY_${Platform.isAndroid ? 'ANDROID' : 'IOS'}']!,
          boxDecoration: BoxDecoration(
              color: const Color(0x8c232323),
              borderRadius: BorderRadius.circular(12.0)),
          inputDecoration: InputDecoration(
            hintText: 'SF Bay Area',
            prefixIcon: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Icon(Icons.location_on, color: Color(0xffFF1DA5)),
            ),
            hintStyle: const TextStyle(
              color: Color(0xffFF1DA5),
              fontSize: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                  color: Color(0xffFF1DA5),
                  width: 1), // Enabled state border color
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                  color: Color(0xffFF1DA5),
                  width: 1), // Focused state border color
            ),
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          ),
          textStyle: const TextStyle(color: Color(0xffFF1DA5)),
          debounceTime: 800,
          countries: ["us"],
          isLatLngRequired: true,
          getPlaceDetailWithLatLng: (Prediction prediction) {
            if (widget.onLocationSelected != null) {
              widget.onLocationSelected!(prediction.description ?? "");
            }
          },
          itemClick: (Prediction prediction) {
            _locationController.text = prediction.description ?? "";
            _locationController.selection = TextSelection.fromPosition(
                TextPosition(offset: _locationController.text.length));
          },
        ));
  }
}
