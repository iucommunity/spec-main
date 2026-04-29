import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/widgets/custom_navbar.dart';
import 'package:spectraven/design/widgets/glass_bottom_nav.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';

class MainWrapper extends StatelessWidget {
  const MainWrapper({
    required this.navigationShell,
    super.key,
  });

  final StatefulNavigationShell navigationShell;

  // Branch index → title shown in the top nav bar.
  // Branch 0: Discover/Explore Events, 1: My Events, 2: spacer (FAB),
  // 3: Marketplace, 4: Tickets & Bookings.
  static const List<String> _branchTitles = [
    'Explore Events',
    'My Events',
    '',
    'Marketplace',
    'Tickets & Bookings',
  ];

  @override
  Widget build(BuildContext context) {
    final index = navigationShell.currentIndex;
    final title = (index >= 0 && index < _branchTitles.length)
        ? _branchTitles[index]
        : null;

    return AppScaffold(
      appBar: CustomNavBar(title: (title?.isEmpty ?? true) ? null : title),
      body: navigationShell,
      bottomNavigationBar: GlassBottomNavBar(
        currentIndex: navigationShell.currentIndex,
        onTap: (index) {
          if (index == 2) {
            context.push('/my_events/create');
            return;
          }
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        items: const [
          GlassNavItem(icon: IconlyLight.discovery),
          GlassNavItem(icon: IconlyLight.calendar),
          GlassNavItem.action(icon: IconlyLight.plus),
          GlassNavItem(icon: IconlyLight.star),
          GlassNavItem(icon: IconlyLight.ticket),
        ],
      ),
    );
  }
}
