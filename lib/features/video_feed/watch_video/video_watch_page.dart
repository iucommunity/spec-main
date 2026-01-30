import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/helpers/app_helper.dart';

import 'package:spectraven/core/constants/ui_constants.dart';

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
    return CupertinoPageScaffold(
        child: Stack(children: [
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
              decoration: const BoxDecoration(
                  color: const Color(0x07000000),
                  borderRadius: BorderRadius.all(Radius.circular(8))),
              child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(spacing: 4, children: [
                    buildTabItem("Trending", 0),
                    buildTabItem('Following', 1),
                    buildTabItem("My Videos", 2),
                    buildTabItem('Live Streams', 3)
                  ])))),
      Positioned(
          top: MediaQuery.of(context).padding.top + 70,
          right: 32,
          child: GestureDetector(
              onTap: onTapCamera,
              child: Icon(
                IconlyLight.camera,
                size: 32,
              ))),
    ]));
  }

  buildTabItem(text, index) {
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
                    ? ColorConstants.primaryBlue
                    : Colors.transparent,
                borderRadius: const BorderRadius.all(Radius.circular(8))),
            child: Text(text,
                style: TextStyle(
                    color: index != selected
                        ? ColorConstants.primaryBlue
                        : Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.6))));
  }

  buildVideoFeedOption() {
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
                        print('----------');
                        context.pop('live');
                      })),
            ]));
  }

  onTapCamera() {
    AppHelper.showPopup(context, buildVideoFeedOption(), onPop: (result) {
      print(result);
      if (result == 'live') {
        print('----------');
        context.push('/live_record_setting');
      } else if (result == 'record') {
        context.push('/record_video');
      }
    });
  }
}
