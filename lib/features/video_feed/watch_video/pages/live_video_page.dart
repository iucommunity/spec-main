import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_item_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:preload_page_view/preload_page_view.dart';

class LiveVideoPage extends StatefulWidget {
  final String? initialVideoId;
  const LiveVideoPage({super.key, this.initialVideoId});

  @override
  _LiveVideoPageState createState() => _LiveVideoPageState();
}

class _LiveVideoPageState extends State<LiveVideoPage> {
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
      // Note: Live streams are now in events/{eventId}/live_streams collection
      // This page is kept for backwards compatibility but will always show empty
      // To view live streams, use the online_event_live_view instead
      Query query = FirebaseFirestore.instance
          .collection('videos')
          .where(Filter.or(Filter('who_can_see', isEqualTo: 'everyone'),
              Filter('allowed_users', arrayContains: AuthService.me!.uid)))
          .orderBy('score', descending: true)
          .orderBy('created_at', descending: true)
          .limit(0); // Always return empty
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
        }
      }
    } catch (e) {
      debugPrint('Failed to load videos: $e');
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
    init();
  }

  init() async {
    if (widget.initialVideoId != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('videos')
            .doc(widget.initialVideoId)
            .get();
        videos.add(VideoModel.fromJson(doc.data()!, doc.id));
      } catch (e) {
        debugPrint('Failed to load initial video: $e');
      }
    }
    await loadVideos();
  }

  @override
  Widget build(BuildContext context) {
    return videos.isEmpty && isInitialized
        ? const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: NoDataWidget(
                text: 'No Live Streams right now.\nBe the first to go live'))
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
                  showLive: true,
                ));
  }
}
