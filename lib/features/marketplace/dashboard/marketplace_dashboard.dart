import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:gradient_borders/box_borders/gradient_box_border.dart';

class MarketplaceDashboard extends StatefulWidget {
  const MarketplaceDashboard({super.key});

  @override
  _MarketplaceDashboardState createState() => _MarketplaceDashboardState();
}

class _MarketplaceDashboardState extends State<MarketplaceDashboard> {
  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Marketplace", style: TextStyles.h3),
                const SizedBox(height: 16),
                buildMarketPlaceItem(
                  "Catering",
                  "Discover a wide range of catering services for your events. From gourmet meals to casual buffets, find the perfect match for your occasion and dietary needs.",
                  () {
                    context.push('/marketplace/caterings');
                  },
                ),
                const SizedBox(height: 16),
                buildMarketPlaceItem(
                  "Decorations",
                  "Explore creative and elegant decoration options to transform your venue. Choose from themes, lighting, and custom setups to make your event unforgettable.",
                  () {
                    context.push('/marketplace/decorations');
                  },
                ),
                const SizedBox(height: 16),
                buildMarketPlaceItem(
                  "Venues",
                  "Browse our curated list of venues for weddings, parties, and corporate events. Filter by capacity, location, and amenities to find your ideal space.",
                  () {
                    context.push('/marketplace/venues');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildMarketPlaceItem(
      String title, String description, GestureTapCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: const GradientBoxBorder(
            gradient: LinearGradient(
              colors: [
                Color(0xFFFF1DA5),
                Color(0xFF4D39E7),
                Color(0xFF24F3F0),
              ],
            ),
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyles.h5),
            const SizedBox(height: 8),
            Text(description, style: TextStyles.text),
          ],
        ),
      ),
    );
  }
}
