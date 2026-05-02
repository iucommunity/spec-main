import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/marketplace/vendor/vendor_dashboard_page.dart';

class MarketplaceDashboard extends StatefulWidget {
  const MarketplaceDashboard({super.key});

  @override
  State<MarketplaceDashboard> createState() => _MarketplaceDashboardState();
}

class _MarketplaceDashboardState extends State<MarketplaceDashboard>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  Stream<DocumentSnapshot>? _userStream;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final uid = AuthService.me?.uid;
    if (uid != null) {
      _userStream = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.glassFill,
                borderRadius: BorderRadius.circular(AppRadii.pill),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  gradient: AppGradients.primary,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  boxShadow: AppEffects.glowShadow,
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.5,
                ),
                splashFactory: NoSplash.splashFactory,
                overlayColor: WidgetStateProperty.all(Colors.transparent),
                padding: const EdgeInsets.all(3),
                tabs: const [
                  Tab(text: 'MY SERVICES'),
                  Tab(text: 'DISCOVER SERVICE'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _MyServicesTab(userStream: _userStream),
                const _DiscoverServiceTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// MY SERVICES tab.
/// • Verified vendor → embedded vendor dashboard.
/// • Not a vendor yet → empty-state card with a "+" button to begin
///   vendor onboarding (same destination as the old "Add your service"
///   button, namely `/marketplace/vendor/register`).
class _MyServicesTab extends StatelessWidget {
  final Stream<DocumentSnapshot>? userStream;

  const _MyServicesTab({required this.userStream});

  @override
  Widget build(BuildContext context) {
    if (userStream == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: userStream,
      builder: (context, snapshot) {
        final isVendor = snapshot.hasData &&
            snapshot.data!.exists &&
            (snapshot.data!.data() as Map<String, dynamic>?)?['is_vendor'] == true;

        if (isVendor) {
          // Embed the vendor dashboard content directly so it lives inside
          // the My Services tab without an extra navigation step.
          return const VendorDashboardPage();
        }

        return _NoServicesYetWidget(
          onAddService: () => context.push('/marketplace/vendor/register'),
        );
      },
    );
  }
}

class _NoServicesYetWidget extends StatelessWidget {
  final VoidCallback onAddService;

  const _NoServicesYetWidget({required this.onAddService});

  @override
  Widget build(BuildContext context) {
    // Wrap in a SingleChildScrollView so the empty state can never overflow
    // when the available height is tight (small phones / keyboard open). The
    // ConstrainedBox with minHeight = parent's max keeps content centered
    // when there's plenty of room — same pattern used elsewhere for tall
    // empty states.
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight - 48,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.glassFill,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    size: 36,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'No services yet',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'Become a vendor and start offering catering, decorations, or venues to event organizers.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: onAddService,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: AppGradients.primary,
                      shape: BoxShape.circle,
                      boxShadow: AppEffects.glowShadow,
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      size: 28,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Add your service',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// DISCOVER SERVICE tab — original marketplace browsing UI (catering,
/// decorations, venues), without the page title or "Add your service"
/// button (those moved to the My Services tab).
class _DiscoverServiceTab extends StatelessWidget {
  const _DiscoverServiceTab();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMarketPlaceItem(
              context,
              "Catering",
              "Discover a wide range of catering services for your events. From gourmet meals to casual buffets, find the perfect match for your occasion and dietary needs.",
              Icons.restaurant_rounded,
              () => context.push('/marketplace/caterings'),
            ),
            const SizedBox(height: 16),
            _buildMarketPlaceItem(
              context,
              "Decorations",
              "Explore creative and elegant decoration options to transform your venue. Choose from themes, lighting, and custom setups to make your event unforgettable.",
              Icons.palette_rounded,
              () => context.push('/marketplace/decorations'),
            ),
            const SizedBox(height: 16),
            _buildMarketPlaceItem(
              context,
              "Venues",
              "Browse our curated list of venues for weddings, parties, and corporate events. Filter by capacity, location, and amenities to find your ideal space.",
              Icons.location_city_rounded,
              () => context.push('/marketplace/venues'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMarketPlaceItem(
    BuildContext context,
    String title,
    String description,
    IconData icon,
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
                child: Icon(icon, color: Colors.white, size: 24),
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
                      const Text(
                        'Browse',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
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
