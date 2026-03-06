import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/expandable_text.dart';
import 'package:spectraven/common/components/loading_bar.dart';

import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/models/user_model.dart';
import 'package:spectraven/common/widgets/slide_widget.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/core/models/decoration_model.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'dart:async';

class DecorationDetailScreen extends StatefulWidget {
  final String decorationId;
  const DecorationDetailScreen({required this.decorationId, super.key});
  @override
  _DecorationDetailScreenState createState() => _DecorationDetailScreenState();
}

class _DecorationDetailScreenState extends State<DecorationDetailScreen> {
  int selecteddecoration = 0;
  late Stream<DocumentSnapshot> decorationStream;
  late Future<DocumentSnapshot> future;
  bool showFullText = false;
  @override
  void initState() {
    super.initState();
    future = FirebaseFirestore.instance
        .collection('decorations')
        .doc(widget.decorationId)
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
        body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: FutureBuilder<DocumentSnapshot>(
                future: future,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const NoDataWidget();
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LoadingOverlay();
                  }

                  final rawData = snapshot.data!.data() as Map<String, dynamic>;
                  final vendorId = rawData['vendor_id'] as String?;
                  final currentUid = AuthService.me?.uid;
                  final isOwnListing = vendorId != null && vendorId == currentUid;
                  final decoration = DecorationModel.fromMap(rawData, snapshot.data!.id);
                  return Column(
                    spacing: 16,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        child: SlideWidget(imageUrls: decoration.imageUrls),
                      ),
                      Column(spacing: 16, children: [
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 8,
                            children: [
                              Expanded(
                                  child: Text(decoration.title,
                                      softWrap: true,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ))),
                              Row(spacing: 4, children: [
                                Text(
                                    decoration.averageRating
                                        .toStringAsFixed(1),
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary)),
                                const Icon(Icons.star_outline_rounded,
                                    color: AppColors.primary, size: 18)
                              ])
                            ]),
                        Row(
                            spacing: 8,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const Icon(Icons.attach_money,
                                  color: AppColors.primary, size: 20),
                              Text(
                                  'From  ${NumberFormat.simpleCurrency(name: 'USD').format(decoration.pricePerEvent ?? 0)} / event',
                                  style: const TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textSecondary))
                            ]),
                        ExpandableText(
                            text: decoration.description,
                            style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary)),
                        _buildDetailSection(decoration),
                        if (vendorId != null && vendorId.isNotEmpty && !isOwnListing)
                          _buildVendorOwnerSection(vendorId),
                        if (vendorId != null && vendorId.isNotEmpty && !isOwnListing)
                          _buildBookNowButton(
                            vendorId: vendorId,
                            title: decoration.title,
                            price: (decoration.pricePerEvent ?? 0).toDouble(),
                            priceType: 'perEvent',
                          ),
                      ])
                    ],
                  );
                })));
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
    final currentUid = AuthService.me?.uid;
    if (currentUid == null) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('customer_id', isEqualTo: currentUid)
          .where('listing_id', isEqualTo: widget.decorationId)
          .where('status', whereIn: ['pending', 'confirmed'])
          .limit(1)
          .snapshots(),
      builder: (context, bookingSnapshot) {
        final hasPendingBooking = bookingSnapshot.hasData &&
            bookingSnapshot.data!.docs.isNotEmpty;

        return GestureDetector(
          onTap: hasPendingBooking
              ? null
              : () => context.push(
                    '/marketplace/booking/decoration/${widget.decorationId}',
                    extra: {
                      'vendor_id': vendorId,
                      'listing_title': title,
                      'price': price,
                      'price_type': priceType,
                    },
                  ),
          child: AnimatedOpacity(
            opacity: hasPendingBooking ? 0.5 : 1.0,
            duration: const Duration(milliseconds: 200),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                gradient: AppGradients.primary,
                borderRadius: BorderRadius.circular(AppRadii.md),
                boxShadow: hasPendingBooking ? null : AppEffects.glowShadow,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    hasPendingBooking
                        ? Icons.check_circle_outline
                        : Icons.shopping_cart_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    hasPendingBooking ? 'Booked' : 'Book Now',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailSection(DecorationModel decoration) {
    return Column(
      spacing: 8,
      children: [
        _buildDetailRow(IconlyLight.location, decoration.fullAddress),
        _buildDetailRow(IconlyLight.calling, decoration.phoneNumber),
        _buildDetailRow(Icons.language_sharp, decoration.websiteUrl),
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
