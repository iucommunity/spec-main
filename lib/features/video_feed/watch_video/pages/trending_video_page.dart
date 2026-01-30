import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_item_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:preload_page_view/preload_page_view.dart';

class TrendingVideoPage extends StatefulWidget {
  const TrendingVideoPage({super.key});

  @override
  _TrendingVideoPageState createState() => _TrendingVideoPageState();
}

class _TrendingVideoPageState extends State<TrendingVideoPage> {
  PreloadPageController controller = PreloadPageController();
  DocumentSnapshot? lastDoc;
  List<VideoModel> videos = [];
  int currentPage = 0;
  bool isLoading = false;
  bool isInitialized = false;

  @override
  void initState() {
    super.initState();
    loadVideos();
  }

  loadVideos() async {
    if (isLoading) return;
    isLoading = true;
    try {
      Query query = FirebaseFirestore.instance
          .collection('videos')
          .where(Filter.and(
              Filter.or(Filter('who_can_see', isEqualTo: 'everyone'),
                  Filter('allowed_users', arrayContains: AuthService.me!.uid)),
              Filter('video_status', isEqualTo: 'ready')))
          .orderBy('score', descending: true)
          .orderBy('created_at', descending: true);
      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc!);
      }
      query = query.limit(5);
      final result = await query.get();
      if (result.docs.isNotEmpty) {
        lastDoc = result.docs.last;
        if (mounted) {
          setState(() {
            videos.addAll(result.docs.map((doc) => VideoModel.fromJson(
                doc.data() as Map<String, dynamic>, doc.id)));
          });
          print(videos[0].id);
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
  Widget build(BuildContext context) {
    return videos.isEmpty && isInitialized
        ? const NoDataWidget(text: 'No Trending Videos')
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
                  video: videos[index],
                  play: index == currentPage,
                  showLive: videos[index].videoStatus == 'live_active',
                ));
  }
}
