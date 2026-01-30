import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/widgets/custom_navbar.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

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
    // We use a Scaffold because it allows us to decouple the Body from the Bottom Bar
    // while letting GoRouter manage the body's state.
    return Scaffold(
        // 2. The static top navbar (You can keep your CupertinoPageScaffold logic
        //    inside the branches if you prefer, or wrap the whole Scaffold in it
        //    like you had, but usually, it's cleaner to put the TopBar here).
        appBar: CustomNavBar(),

        // 3. The Body is simply the navigationShell.
        // GoRouter automatically switches the content here based on the current branch.
        body: navigationShell,

        // 4. The Bottom Bar
        bottomNavigationBar: CupertinoTabBar(
          // Remove background color to allow transparency if desired,
          // or set it to match your design.
          backgroundColor: CupertinoColors.systemBackground.withOpacity(0.9),
          currentIndex: navigationShell.currentIndex,
          onTap: _onTap,
          activeColor: ColorConstants.primaryBlue,
          inactiveColor: CupertinoColors.systemGrey,
          items: const [
            BottomNavigationBarItem(
                icon: Icon(IconlyLight.discovery), label: 'Explore'),
            BottomNavigationBarItem(
                icon: Icon(IconlyLight.calendar), label: 'My Events'),
            BottomNavigationBarItem(
                icon: Icon(Icons.add, color: Colors.transparent), label: ''),
            BottomNavigationBarItem(
                icon: Icon(IconlyLight.video), label: 'Videos'),
            BottomNavigationBarItem(
                icon: Icon(IconlyLight.star), label: 'Marketplace'),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: FloatingActionButton(
          backgroundColor: ColorConstants.primaryBlue,
          child: const Icon(IconlyLight.plus, color: Colors.white),
          onPressed: () => context.push('/my_events/create'),
        ));
  }
}
