import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/components/dropdown/custom_dropdown.dart';
import 'package:spectraven/common/components/gradient_button.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/custom_venue_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/create_custom_venue.dart';
import 'package:flutter/material.dart';

class VenueDropdown extends StatefulWidget {
  const VenueDropdown(
      {super.key, required this.nextEventPage, required this.setCustomVenue});
  final VoidCallback nextEventPage;
  final Function(String venueId) setCustomVenue;

  @override
  _VenueDropdownState createState() => _VenueDropdownState();
}

class _VenueDropdownState extends State<VenueDropdown> {
  List<CustomVenueModel> customVenues = [];
  String? venueId = null;
  StreamSubscription? subscription;
  final GlobalKey<CustomDropdownState> key = GlobalKey<CustomDropdownState>();
  @override
  void initState() {
    super.initState();
    loadCustomVenues();
  }

  loadCustomVenues() async {
    try {
      final data = await FirebaseFirestore.instance
          .collection('custom_venues')
          .where('user_id', isEqualTo: AuthService.me!.uid)
          .orderBy('title')
          .get();
      if (mounted) {
        setState(() {
          customVenues = data.docs.map((venue) {
            return CustomVenueModel.fromMap(venue.data(), venue.id);
          }).toList();
        });
      }
    } catch (e) {
      print('Failed to get venues $e');
    }
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      CustomDropdown(
          key: key,
          onSelected: (val) {
            venueId = val;
          },
          value: venueId,
          placeholder: customVenues.isEmpty ? 'No Venue' : 'Select a Venue',
          options: customVenues
              .map((venue) => MapEntry(venue.title, venue.id))
              .toList()),
      const SizedBox(height: 20),
      GestureDetector(
          onTap: () {
            AppHelper.showPopup(context, const CustomVenueInfoWidget(),
                onPop: (p0) {
              if (p0 != null) {
                setState(() {
                  customVenues.add(p0);
                  customVenues.sort((a, b) => a.title.compareTo(b.title));
                  venueId = p0.id;
                });
              }
            });
          },
          child: const Text("Add a custom venue",
              style: TextStyle(
                  color: ColorConstants.primaryBlue,
                  decoration: TextDecoration.underline,
                  decorationColor: ColorConstants.primaryBlue))),
      const SizedBox(height: 38),
      MyButton(onPressed: () {
        widget.setCustomVenue(venueId!);
        widget.nextEventPage();
      }),
    ]);
  }
}
