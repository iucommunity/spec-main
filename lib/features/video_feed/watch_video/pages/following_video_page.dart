import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/video_service.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_item_page.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:flutter/material.dart';
import 'package:preload_page_view/preload_page_view.dart';

class FollowingVideoPage extends StatefulWidget {
  const FollowingVideoPage({super.key});

  @override
  _FollowingVideoPageState createState() => _FollowingVideoPageState();
}

class _FollowingVideoPageState extends State<FollowingVideoPage> {
  PreloadPageController controller = PreloadPageController();
  DocumentSnapshot? lastDoc;
  List<VideoModel> videos = [];
  int currentPage = 0;
  bool isLoading = false;
  bool isInitialized = false;
  loadVideos() async {
    if (isLoading) return;
    isLoading = true;
    try {
      Query query = FirebaseFirestore.instance
          .collection('users')
          .doc(AuthService.me!.uid)
          .collection('feeds')
          .orderBy('created_at', descending: true)
          .limit(10);
      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc!);
      }
      final result = await query.get();
      if (result.docs.isNotEmpty) {
        lastDoc = result.docs.last;
        final videoIds = result.docs.map((doc) => doc.id).toList();
        final newVideos = (await FirebaseFirestore.instance
                .collection('videos')
                .where(FieldPath.documentId, whereIn: videoIds)
                .get())
            .docs
            .map((video) => VideoModel.fromJson(video.data(), video.id));
        if (mounted) {
          setState(() {
            videos.addAll(newVideos);
          });
        }
      }
    } catch (e) {
      print('---------------Failed to load videos $e');
    } finally {
      isLoading = false;
      if (!isInitialized && mounted) {
        setState(() {
          isInitialized = true;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    loadVideos();
  }

  @override
  Widget build(BuildContext context) {
    return videos.isEmpty && isInitialized
        ? const NoDataWidget(text: 'No Videos from People You Follow')
        : PreloadPageView.builder(
            preloadPagesCount: 5,
            controller: controller,
            scrollDirection: Axis.vertical,
            itemCount: videos.length,
            onPageChanged: (page) {
              setState(() {
                currentPage = page;
              });
              if (page == videos.length - 1 && videos.length > 1) {
                loadVideos();
              }
            },
            itemBuilder: (context, index) => VideoItemPage(
                video: videos[index], play: index == currentPage));
  }
}
