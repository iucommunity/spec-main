import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/expandable_text.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';

import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/models/user_model.dart';
import 'package:spectraven/common/widgets/slide_widget.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/core/models/venue_model.dart';

import 'package:flutter/material.dart';
import 'package:spectraven/core/services/event_service.dart';
import 'dart:async';

import 'package:spectraven/features/explore_events/all_events/widgets/select_event.dart';
import 'package:go_router/go_router.dart';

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
    return AppScaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
        ),
        body: Column(children: [
          Expanded(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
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
                        final rawData = snapshot.data!.data() as Map<String, dynamic>;
                        final vendorId = rawData['vendor_id'] as String?;
                        return Column(
                          spacing: 16,
                          children: [
                            ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(AppRadii.md),
                              child: SlideWidget(imageUrls: venue.imageUrls),
                            ),
                            Column(spacing: 16, children: [
                              Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  spacing: 8,
                                  children: [
                                    Expanded(
                                        child: Text(venue.title,
                                            softWrap: true,
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textPrimary,
                                            ))),
                                    Row(spacing: 4, children: [
                                      Text(
                                          venue.averageRating
                                              .toStringAsFixed(1),
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color:
                                                  AppColors.textSecondary)),
                                      const Icon(Icons.star_outline_rounded,
                                          color: AppColors.primary, size: 18)
                                    ])
                                  ]),
                              Row(
                                  spacing: 8,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.attach_money,
                                        color: AppColors.primary, size: 20),
                                    if (venue.priceType == 'perPerson')
                                      Text(
                                          'From  ${NumberFormat.simpleCurrency(name: 'USD').format(venue.pricePerPerson ?? 0)} / person',
                                          style: const TextStyle(
                                              fontSize: 14,
                                              color: AppColors.textSecondary))
                                    else
                                      Text(
                                          'From  ${NumberFormat.simpleCurrency(name: 'USD').format(venue.pricePerEvent ?? 0)} / event',
                                          style: const TextStyle(
                                              fontSize: 14,
                                              color: AppColors.textSecondary))
                                  ]),
                              if (venue.priceType == 'perEvent' && venue.capacity != null)
                                Row(
                                    spacing: 8,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.people_outline,
                                          color: AppColors.primary, size: 20),
                                      Text(
                                          'Max capacity: ${venue.capacity} people',
                                          style: const TextStyle(
                                              fontSize: 14,
                                              color: AppColors.textSecondary))
                                    ]),
                              ExpandableText(
                                  text: venue.description,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textSecondary)),
                              _buildDetailSection(venue),
                              if (vendorId != null && vendorId.isNotEmpty)
                                _buildVendorOwnerSection(vendorId),
                              if (vendorId != null && vendorId.isNotEmpty)
                                _buildBookNowButton(
                                  vendorId: vendorId,
                                  title: venue.title,
                                  price: venue.priceType == 'perPerson'
                                      ? (venue.pricePerPerson ?? 0).toDouble()
                                      : (venue.pricePerEvent ?? 0).toDouble(),
                                  priceType: venue.priceType,
                                ),
                            ])
                          ],
                        );
                      }))),
          Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
              child: SafeArea(
                top: false,
                child: _buildSetVenueButton(),
              ))
        ]));
  }

  Widget _buildSetVenueButton() {
    return GestureDetector(
      onTap: () {
        AppHelper.showPopup(context, const SelectEvent(), onPop: (val) async {
          if (val != null) {
            AppHelper.setShowLoading(true);
            try {
              await EventService.updateVenue(false, val, widget.venueId);
            } catch (e) {
              AppHelper.showAlert(
                  context: context, content: 'Failed to set');
            } finally {
              AppHelper.setShowLoading(false);
            }
          }
        });
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: AppGradients.primary,
          borderRadius: BorderRadius.circular(AppRadii.md),
          boxShadow: AppEffects.glowShadow,
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(IconlyLight.location, color: Colors.white, size: 20),
            SizedBox(width: 10),
            Text(
              'Set As Event Venue',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVendorOwnerSection(String vendorId) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(vendorId)
          .get(),
      builder: (context, userSnapshot) {
        if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
          return const SizedBox.shrink();
        }
        final userData =
            userSnapshot.data!.data() as Map<String, dynamic>;
        final user = UserModel.fromJson(userData, userSnapshot.data!.id);
        return GestureDetector(
          onTap: () => context.push('/browse_profile/$vendorId'),
          behavior: HitTestBehavior.translucent,
          child: Row(
            spacing: 16,
            children: [
              AvatarWidget(
                avatarUrl: user.avatarUrl,
                name: user.firstName,
                radius: 24,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      '${user.firstName} ${user.lastName}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Text(
                      'Service Provider',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBookNowButton({
    required String vendorId,
    required String title,
    required double price,
    required String priceType,
  }) {
    return GestureDetector(
      onTap: () => context.push(
        '/marketplace/booking/venue/${widget.venueId}',
        extra: {
          'vendor_id': vendorId,
          'listing_title': title,
          'price': price,
          'price_type': priceType,
        },
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: AppGradients.primary,
          borderRadius: BorderRadius.circular(AppRadii.md),
          boxShadow: AppEffects.glowShadow,
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_cart_outlined, color: Colors.white, size: 20),
            SizedBox(width: 10),
            Text(
              'Book Now',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailSection(VenueModel venue) {
    return Column(
      spacing: 8,
      children: [
        _buildDetailRow(IconlyLight.location, venue.fullAddress),
        _buildDetailRow(IconlyLight.calling, venue.phoneNumber),
        if (venue.websiteUrl.isNotEmpty)
          _buildDetailRow(Icons.language_sharp, venue.websiteUrl),
        if (venue.instagramUrl.isNotEmpty)
          _buildDetailRow(Icons.camera_alt_outlined, venue.instagramUrl),
        if (venue.tiktokUrl.isNotEmpty)
          _buildDetailRow(Icons.music_note_outlined, venue.tiktokUrl),
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String text) {
    return Container(
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.glassBorder),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: AppColors.icon, size: 20),
            const SizedBox(width: 16.0),
            Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 14, color: AppColors.textSecondary)),
            ),
          ],
        ));
  }
}
