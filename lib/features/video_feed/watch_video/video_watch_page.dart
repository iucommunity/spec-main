import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/design/tokens.dart';

import 'package:spectraven/features/video_feed/watch_video/pages/following_video_page.dart';
import 'package:spectraven/features/video_feed/watch_video/pages/live_video_page.dart';
import 'package:spectraven/features/video_feed/watch_video/pages/my_video_page.dart';
import 'package:spectraven/features/video_feed/watch_video/pages/trending_video_page.dart';
import 'package:flutter/material.dart';

class VideoWatchPage extends StatefulWidget {
  final int? initialIndex;
  final String? initialVideoId;
  const VideoWatchPage({super.key, this.initialIndex, this.initialVideoId});

  @override
  _VideoWatchPageState createState() => _VideoWatchPageState();
}

class _VideoWatchPageState extends State<VideoWatchPage>
    with SingleTickerProviderStateMixin {
  int selected = 0;
  bool _menuOpen = false;

  AnimationController? _menuAnimController;
  Animation<double>? _menuSlide;
  Animation<double>? _menuFade;

  final List<_TabInfo> _tabs = const [
    _TabInfo(Icons.local_fire_department_rounded, 'Trending'),
    _TabInfo(Icons.people_alt_rounded, 'Following'),
    _TabInfo(Icons.video_library_rounded, 'My Videos'),
    _TabInfo(Icons.sensors_rounded, 'Live'),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialIndex != null) {
      selected = widget.initialIndex!;
    }

    _menuAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _menuSlide = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _menuAnimController!, curve: Curves.easeOutCubic),
    );
    _menuFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _menuAnimController!, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _menuAnimController?.dispose();
    super.dispose();
  }

  void _toggleMenu() {
    if (_menuAnimController == null) return;
    setState(() => _menuOpen = !_menuOpen);
    if (_menuOpen) {
      _menuAnimController!.forward();
    } else {
      _menuAnimController!.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        // Video feed
        selected == 0
            ? const TrendingVideoPage()
            : selected == 1
                ? const FollowingVideoPage()
                : selected == 2
                    ? const MyVideoPage()
                    : LiveVideoPage(initialVideoId: widget.initialVideoId),

        // Bottom-right add video FAB
        Positioned(
          bottom: 24 + MediaQuery.of(context).padding.bottom,
          right: 16,
          child: GestureDetector(
            onTap: onTapCamera,
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                gradient: AppGradients.primary,
                shape: BoxShape.circle,
                boxShadow: AppEffects.glowShadow,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                ),
              ),
              child: const Icon(Icons.add_rounded,
                  color: Colors.white, size: 28),
            ),
          ),
        ),

        // Top-right menu toggle
        Positioned(
          top: topPad + 12,
          right: 16,
          child: GestureDetector(
            onTap: _toggleMenu,
            child: AnimatedContainer(
              duration: AppDurations.fast,
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.4),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.15),
                ),
              ),
              child: AnimatedSwitcher(
                duration: AppDurations.fast,
                child: _menuOpen
                    ? const Icon(Icons.close_rounded,
                        key: ValueKey('close'),
                        color: Colors.white,
                        size: 22)
                    : const Icon(Icons.menu_rounded,
                        key: ValueKey('menu'),
                        color: Colors.white,
                        size: 22),
              ),
            ),
          ),
        ),

        // Slide-in tab menu (from right)
        if (_menuOpen && _menuFade != null)
          Positioned.fill(
            child: GestureDetector(
              onTap: _toggleMenu,
              child: AnimatedBuilder(
                animation: _menuFade!,
                builder: (context, child) => Container(
                  color:
                      Colors.black.withValues(alpha: 0.5 * _menuFade!.value),
                ),
              ),
            ),
          ),
        if (_menuSlide != null && _menuFade != null)
          AnimatedBuilder(
            animation: _menuSlide!,
            builder: (context, child) => Positioned(
              top: topPad + 62,
              right: 16 + (_menuSlide!.value * 200),
              child: Opacity(
                opacity: _menuFade!.value,
                child: child,
              ),
            ),
            child: _buildTabMenu(),
          ),
      ]),
    );
  }

  Widget _buildTabMenu() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.glassBorder),
        boxShadow: AppEffects.cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: _tabs.asMap().entries.map((entry) {
          final i = entry.key;
          final tab = entry.value;
          final isActive = i == selected;
          return GestureDetector(
            onTap: () {
              setState(() => selected = i);
              _toggleMenu();
            },
            child: AnimatedContainer(
              duration: AppDurations.fast,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(tab.icon,
                      size: 18,
                      color:
                          isActive ? AppColors.primary : AppColors.textMuted),
                  const SizedBox(width: 10),
                  Text(
                    tab.label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                      color: isActive
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildVideoFeedOption() {
    return Column(children: [
      // Record a Video button
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () =>
            Navigator.of(context, rootNavigator: true).pop('record'),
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
              Icon(IconlyLight.video, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Text('Record a Video',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  )),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      // Live Video button
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () =>
            Navigator.of(context, rootNavigator: true).pop('live'),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.glassFill,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border:
                Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.error,
                ),
              ),
              const SizedBox(width: 10),
              const Text('Go Live',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    letterSpacing: 0.3,
                  )),
            ],
          ),
        ),
      ),
    ]);
  }

  onTapCamera() {
    AppHelper.showPopup(context, _buildVideoFeedOption(), onPop: (result) {
      if (result == 'live') {
        context.push('/live_record_setting');
      } else if (result == 'record') {
        context.push('/record_video');
      }
    });
  }
}

class _TabInfo {
  final IconData icon;
  final String label;
  const _TabInfo(this.icon, this.label);
}
