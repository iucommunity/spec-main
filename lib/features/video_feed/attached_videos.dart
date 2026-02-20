import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/widgets/PaginatedFirestoreListView.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_item_page.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_list_item.dart';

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
    super.initState();
    query = FirebaseFirestore.instance
        .collection('videos')
        .where('event_id', isEqualTo: widget.eventId)
        .where(Filter.or(
          Filter('who_can_see', isEqualTo: 'everyone'),
          Filter('user.id', isEqualTo: AuthService.me!.uid),
          Filter('allowed_users', arrayContains: AuthService.me!.uid),
        ))
        .orderBy('score', descending: true);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppGradients.background),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const GlassAppBar(title: 'Attached Videos'),
        body: SafeArea(
          top: false,
          child: PaginatedFirestoreListView(
            pageSize: 6,
            query: query,
            noDataString: 'No Attached Videos',
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            fromJson: (json, id) => VideoModel.fromJson(json, id),
            itemBuilder: (video, index) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: () {
                  showCupertinoModalPopup(
                    context: context,
                    useRootNavigator: true,
                    builder: (context) =>
                        VideoItemPage(video: video, play: true),
                  );
                },
                behavior: HitTestBehavior.translucent,
                child: VideoListItem(video: video),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
