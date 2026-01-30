import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:spectraven/common/widgets/PaginatedFirestoreListView.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_item_page.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_list_item.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class AttachedVideos extends StatefulWidget {
  final String eventId;
  const AttachedVideos({super.key, required this.eventId});

  @override
  _AttachedVideosState createState() => _AttachedVideosState();
}

class _AttachedVideosState extends State<AttachedVideos> {
  late Query query;
  @override
  void initState() {
    query = FirebaseFirestore.instance
        .collection('videos')
        .where('event_id', isEqualTo: widget.eventId)
        .where(Filter.or(Filter('who_can_see', isEqualTo: 'everyone'),
            Filter('allowed_users', arrayContains: AuthService.me!.uid)))
        .orderBy('score', descending: true);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top, 16, 16),
      decoration: const BoxDecoration(
          image: DecorationImage(
              image: AssetImage('assets/backgrounds/attached_videos.png'),
              fit: BoxFit.cover)),
      child: Column(children: [
        Row(children: [
          IconButton(
              iconSize: 24,
              onPressed: () {
                Navigator.pop(context);
              },
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Color(0xFFEAECED))),
          Text("Attached Videos", style: TextStyles.h3)
        ]),
        const SizedBox(height: 28),
        Expanded(
            child: PaginatedFirestoreListView(
                pageSize: 2,
                query: query,
                noDataString: 'No Attached Videos',
                fromJson: (json, id) => VideoModel.fromJson(json, id),
                itemBuilder: (video, index) => GestureDetector(
                    onTap: () {
                      showCupertinoModalPopup(
                          context: context,
                          useRootNavigator: true,
                          builder: (context) =>
                              VideoItemPage(video: video, play: true));
                    },
                    behavior: HitTestBehavior.translucent,
                    child: VideoListItem(video: video))))
      ]),
    );
  }
}
