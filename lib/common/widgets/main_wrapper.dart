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

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: CustomNavBar(),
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
