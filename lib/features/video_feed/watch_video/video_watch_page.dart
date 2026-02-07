import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/action_button.dart';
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

class _VideoWatchPageState extends State<VideoWatchPage> {
  int selected = 0;

  @override
  void initState() {
    if (widget.initialIndex != null) {
      selected = widget.initialIndex!;
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Colors.black,
        body: Stack(children: [
          selected == 0
              ? const TrendingVideoPage()
              : selected == 1
                  ? const FollowingVideoPage()
                  : selected == 2
                      ? const MyVideoPage()
                      : LiveVideoPage(initialVideoId: widget.initialVideoId),
          Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              left: 16,
              right: 16,
              child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                      color: AppColors.glassFill,
                      border: Border.all(color: AppColors.glassBorder),
                      borderRadius: BorderRadius.circular(AppRadii.sm)),
                  child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(spacing: 4, children: [
                        _buildTabItem("Trending", 0),
                        _buildTabItem('Following', 1),
                        _buildTabItem("My Videos", 2),
                        _buildTabItem('Live Streams', 3)
                      ])))),
          Positioned(
              top: MediaQuery.of(context).padding.top + 70,
              right: 32,
              child: GestureDetector(
                  onTap: onTapCamera,
                  child: const Icon(
                    IconlyLight.camera,
                    size: 32,
                    color: Colors.white,
                  ))),
        ]));
  }

  Widget _buildTabItem(String text, int index) {
    return GestureDetector(
        onTap: () {
          setState(() {
            selected = index;
          });
        },
        child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
                color: index == selected
                    ? AppColors.primary
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadii.xs)),
            child: Text(text,
                style: TextStyle(
                    color: index == selected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.7),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.6))));
  }

  Widget _buildVideoFeedOption() {
    return Builder(
        builder: (context1) => Column(children: [
              SizedBox(
                  width: double.infinity,
                  child: ActionButton(
                      buttonText: 'Record a Video',
                      onPressed: () {
                        context.pop('record');
                      })),
              const SizedBox(height: 16),
              SizedBox(
                  width: double.infinity,
                  child: ActionButton(
                      buttonText: 'Live Video',
                      onPressed: () {
                        context.pop('live');
                      })),
            ]));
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
