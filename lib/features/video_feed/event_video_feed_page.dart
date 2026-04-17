import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:preload_page_view/preload_page_view.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_item_page.dart';

/// Full-screen vertical video feed showing attendee-submitted videos for an event.
class EventVideoFeedPage extends StatefulWidget {
  final String eventId;
  final String organizerId;

  const EventVideoFeedPage({
    super.key,
    required this.eventId,
    required this.organizerId,
  });

  @override
  State<EventVideoFeedPage> createState() => _EventVideoFeedPageState();
}

class _EventVideoFeedPageState extends State<EventVideoFeedPage> {
  final _controller = PreloadPageController();
  final _me = AuthService.me!.uid;
  List<VideoModel> _videos = [];
  int _currentPage = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadVideos();
  }

  Future<void> _loadVideos() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('videos')
          .where('event_id', isEqualTo: widget.eventId)
          .where(Filter.or(
            Filter('who_can_see', isEqualTo: 'everyone'),
            Filter('user.id', isEqualTo: _me),
            Filter('allowed_users', arrayContains: _me),
          ))
          .orderBy('score', descending: true)
          .get();

      final videos = snapshot.docs
          .map((doc) {
            final data = doc.data();
            // CRITICAL: Exclude live streams from event videos widget
            final isLive = data['is_live'] == true;
            final videoStatus = data['video_status'] as String?;
            final isLiveStatus = videoStatus != null &&
                (videoStatus.contains('live') || videoStatus.contains('processing'));

            if (isLive || isLiveStatus) return null;
            return VideoModel.fromJson(data, doc.id);
          })
          .whereType<VideoModel>()
          .where((v) =>
              v.user.id != widget.organizerId &&
              v.playbackId != null &&
              v.playbackId!.isNotEmpty &&
              ((v.publishStatus == 'approved') ||
                  (v.publishStatus != 'approved' && v.user.id == _me)))
          .toList();

      if (mounted) setState(() => _videos = videos);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : _videos.isEmpty
              ? const Center(
                  child: Text(
                    'No video feeds yet',
                    style: TextStyle(fontSize: 16, color: Colors.white54),
                  ),
                )
              : PreloadPageView.builder(
                  preloadPagesCount: 3,
                  controller: _controller,
                  scrollDirection: Axis.vertical,
                  itemCount: _videos.length,
                  onPageChanged: (page) =>
                      setState(() => _currentPage = page),
                  itemBuilder: (context, index) => VideoItemPage(
                    video: _videos[index],
                    play: index == _currentPage,
                    displayMode: VideoDisplayMode.avatarHeartComment,
                  ),
                ),
    );
  }
}
