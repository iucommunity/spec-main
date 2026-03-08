import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/marketplace/dashboard/widget/animated_category_icon.dart';

class MarketplaceDashboard extends StatefulWidget {
  const MarketplaceDashboard({super.key});

  @override
  _MarketplaceDashboardState createState() => _MarketplaceDashboardState();
}

class _MarketplaceDashboardState extends State<MarketplaceDashboard> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        "Marketplace",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    _buildVendorButton(),
                  ],
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () => context.push('/bookings'),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.glassFillLight,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(color: AppColors.glassBorder),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: AppGradients.primary,
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                          ),
                          child: const Icon(Icons.receipt_long_rounded,
                              color: Colors.white, size: 18),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'My Bookings',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded,
                            color: AppColors.textMuted, size: 22),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _buildMarketPlaceItem(
                  "Catering",
                  "Discover a wide range of catering services for your events. From gourmet meals to casual buffets, find the perfect match for your occasion and dietary needs.",
                  CategoryType.catering,
                  () => context.push('/marketplace/caterings'),
                ),
                const SizedBox(height: 16),
                _buildMarketPlaceItem(
                  "Decorations",
                  "Explore creative and elegant decoration options to transform your venue. Choose from themes, lighting, and custom setups to make your event unforgettable.",
                  CategoryType.decoration,
                  () => context.push('/marketplace/decorations'),
                ),
                const SizedBox(height: 16),
                _buildMarketPlaceItem(
                  "Venues",
                  "Browse our curated list of venues for weddings, parties, and corporate events. Filter by capacity, location, and amenities to find your ideal space.",
                  CategoryType.venue,
                  () => context.push('/marketplace/venues'),
                ),
              ],
            ),
          ),
        ),
    );
  }

  Widget _buildVendorButton() {
    final uid = AuthService.me?.uid;
    if (uid == null) return const SizedBox.shrink();

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots(),
      builder: (context, snapshot) {
        final isVendor = snapshot.hasData &&
            snapshot.data!.exists &&
            (snapshot.data!.data() as Map<String, dynamic>?)?['is_vendor'] == true;
        return GestureDetector(
          onTap: () {
            if (isVendor) {
              context.push('/marketplace/vendor/dashboard');
            } else {
              context.push('/marketplace/vendor/register');
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              gradient: AppGradients.primary,
              borderRadius: AppRadii.pillBorder,
              boxShadow: AppEffects.glowShadow,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isVendor ? Icons.storefront_rounded : Icons.add_rounded,
                  size: 16,
                  color: AppColors.textOnPrimary,
                ),
                const SizedBox(width: 6),
                Text(
                  isVendor ? 'View Your Service' : 'Add your service',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textOnPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMarketPlaceItem(
    String title,
    String description,
    CategoryType categoryType,
    GestureTapCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.glassFillLight,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(color: AppColors.glassBorderBlue),
          boxShadow: AppEffects.cardShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: AppGradients.primary,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                boxShadow: AppEffects.glowShadow,
              ),
              child: Center(
                child: AnimatedCategoryIcon(type: categoryType, size: 24),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        'Browse',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
