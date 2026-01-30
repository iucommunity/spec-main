import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/expandable_text.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';

import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/slide_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/venue_model.dart';

import 'package:flutter/material.dart';
import 'package:spectraven/core/services/event_service.dart';
import 'dart:async';

import 'package:spectraven/features/explore_events/all_events/widgets/select_event.dart';

class VenueDetailScreen extends StatefulWidget {
  final String venueId;
  const VenueDetailScreen({required this.venueId, super.key});
  @override
  _VenueDetailScreenState createState() => _VenueDetailScreenState();
}

class _VenueDetailScreenState extends State<VenueDetailScreen> {
  int selectedVenue = 0;
  late Stream<DocumentSnapshot> venueStream;
  late Future<DocumentSnapshot> future;
  bool showFullText = false;

  @override
  void initState() {
    super.initState();
    future = FirebaseFirestore.instance
        .collection('venues')
        .doc(widget.venueId)
        .get();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(),
        child: SafeArea(
            child: Column(children: [
          Expanded(
              child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(24, 24, 24, 0),
                  child: FutureBuilder<DocumentSnapshot>(
                      future: future,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const NoDataWidget();
                        }

                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const LoadingOverlay();
                        }

                        final venue = VenueModel.fromMap(
                            snapshot.data!.data() as Map<String, dynamic>,
                            snapshot.data!.id);
                        return Column(
                          spacing: 16,
                          children: [
                            SlideWidget(imageUrls: venue.imageUrls),
                            Column(spacing: 16, children: [
                              Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  spacing: 8,
                                  children: [
                                    Expanded(
                                        child: Text(venue.title,
                                            softWrap: true,
                                            style: TextStyles.h4)),
                                    Row(spacing: 4, children: [
                                      Text(
                                          venue.averageRating
                                              .toStringAsFixed(1),
                                          style: TextStyles.textSmall),
                                      const Icon(Icons.star_outline_rounded,
                                          color: ColorConstants.primaryBlue)
                                    ])
                                  ]),
                              Row(
                                  spacing: 8,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Icon(Icons.money),
                                    Text(
                                        'From  ${NumberFormat.simpleCurrency(name: 'USD').format(venue.pricePerEvent ?? 0)} / event',
                                        style: TextStyles.text)
                                  ]),
                              ExpandableText(
                                  text: venue.description,
                                  style: TextStyles.text),
                              _buildDetailSection(venue),
                            ])
                          ],
                        );
                      }))),
          Padding(
              padding: EdgeInsetsGeometry.symmetric(horizontal: 24),
              child: SizedBox(
                  width: double.infinity,
                  child: ActionButton(
                      buttonText: 'Set As Event Venue',
                      onPressed: () {
                        AppHelper.showPopup(context, const SelectEvent(),
                            onPop: (val) async {
                          if (val != null) {
                            AppHelper.setShowLoading(true);
                            try {
                              await EventService.updateVenue(
                                false,
                                val,
                                widget.venueId,
                              );
                            } catch (e) {
                              AppHelper.showAlert(
                                  context: context, content: 'Failed to set');
                            } finally {
                              AppHelper.setShowLoading(false);
                            }
                          }
                        });
                      })))
        ])));
  }

  Widget _buildDetailSection(VenueModel venue) {
    return Column(
      children: [
        _buildDetailRow(IconlyLight.location, venue.fullAddress),
        _buildDetailRow(IconlyLight.calling, venue.phoneNumber),
        _buildDetailRow(Icons.language_sharp, venue.websiteUrl),
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String text) {
    return Card.outlined(
        color: ColorConstants.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 5,
        child: Padding(
          padding: EdgeInsetsGeometry.all(16),
          child: Row(
            children: [
              // Icon(icon, color: isOpen ? Colors.green : Colors.white),
              Icon(icon),
              const SizedBox(width: 16.0),
              Expanded(
                child: Text(text, style: TextStyles.text),
              ),
            ],
          ),
        ));
  }
}
