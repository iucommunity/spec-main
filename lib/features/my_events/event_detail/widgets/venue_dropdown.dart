import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/components/dropdown/custom_dropdown.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/design/tokens.dart';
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
  CustomVenueModel? selectedVenue;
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
      debugPrint('Failed to get venues: $e');
    }
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(spacing: 20, children: [
      const Text('Select Venue',
          style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary)),
      CustomDropdown(
          key: key,
          onSelected: (val) {
            setState(() {
              selectedVenue = val;
            });
          },
          value: selectedVenue,
          placeholder: customVenues.isEmpty ? 'No Venue' : 'Select a Venue',
          options: customVenues
              .map((venue) => MapEntry(
                    '${venue.title}\n${venue.fullyAddress ?? venue.address}',
                    venue,
                  ))
              .toList()),
      GestureDetector(
          onTap: () {
            AppHelper.showPopup(context, const CustomVenueInfoWidget(),
                onPop: (p0) {
              if (p0 != null) {
                setState(() {
                  customVenues.add(p0);
                  customVenues.sort((a, b) => a.title.compareTo(b.title));
                  selectedVenue = p0;
                });
              }
            });
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              const Icon(Icons.add_circle_outline,
                  color: AppColors.primary, size: 18),
              Text("Add a custom venue",
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary)),
            ],
          )),
      const SizedBox(height: 18),
      MyButton(onPressed: () {
        widget.setCustomVenue(selectedVenue!.id);
        widget.nextEventPage();
      }),
    ]);
  }
}
