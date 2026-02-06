import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/widgets/custom_navbar.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/glass_bottom_nav.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';

class MainWrapper extends StatelessWidget {
  const MainWrapper({
    required this.navigationShell,
    super.key,
  });

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) {
    if (index == 2) return; // Ignore the middle FAB slot
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: CustomNavBar(),
      body: navigationShell,
      bottomNavigationBar: GlassBottomNavBar(
        currentIndex: navigationShell.currentIndex,
        onTap: _onTap,
        items: const [
          GlassNavItem(icon: IconlyLight.discovery, label: 'Explore'),
          GlassNavItem(icon: IconlyLight.calendar, label: 'Events'),
          GlassNavItem.spacer(),
          GlassNavItem(icon: IconlyLight.video, label: 'Videos'),
          GlassNavItem(icon: IconlyLight.star, label: 'Market'),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppGradients.primary,
          boxShadow: AppEffects.glowShadow,
        ),
        child: FloatingActionButton(
          backgroundColor: Colors.transparent,
          elevation: 0,
          highlightElevation: 0,
          child: const Icon(IconlyLight.plus, color: Colors.white),
          onPressed: () => context.push('/my_events/create'),
        ),
      ),
    );
  }
}
