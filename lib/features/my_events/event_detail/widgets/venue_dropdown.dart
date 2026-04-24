import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/components/dropdown/custom_dropdown.dart';
import 'package:spectraven/common/components/dropdown/dropdownbutton2.dart';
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
      Material(
          color: Colors.transparent,
          child: DropdownButtonHideUnderline(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: DropdownButton2<CustomVenueModel>(
                isExpanded: true,
                value: selectedVenue,
                hint: Text(
                  customVenues.isEmpty ? 'No Venue' : 'Select a Venue',
                  style: const TextStyle(
                    fontSize: 16,
                    color: AppColors.textMuted,
                  ),
                ),
                onChanged: (val) {
                  setState(() {
                    selectedVenue = val;
                  });
                },
                items: customVenues
                    .map((venue) => DropdownMenuItem<CustomVenueModel>(
                          value: venue,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            spacing: 4,
                            children: [
                              Text(
                                venue.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                venue.fullyAddress ?? venue.address,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ))
                    .toList(),
                buttonDecoration: BoxDecoration(
                  color: AppColors.glassFill,
                  border: Border.all(
                    color: AppColors.glassBorder,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                dropdownDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.glassBorder),
                ),
                buttonPadding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                dropdownMaxHeight: 250,
                customButton: selectedVenue != null
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          spacing: 4,
                          children: [
                            Text(
                              selectedVenue!.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              selectedVenue!.fullyAddress ??
                                  selectedVenue!.address,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      )
                    : null,
                icon: const Icon(Icons.keyboard_arrow_down,
                    color: AppColors.textMuted),
              ),
            ),
          )),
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
