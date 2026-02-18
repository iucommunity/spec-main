import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_item_page.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:flutter/material.dart';
import 'package:preload_page_view/preload_page_view.dart';

class FollowingVideoPage extends StatefulWidget {
  final VoidCallback? onTapCamera;
  const FollowingVideoPage({super.key, this.onTapCamera});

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
        ? _buildEmptyState()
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_rounded, size: 48, color: AppColors.textMuted),
          const SizedBox(height: 12),
          const Text(
            'No Videos from People You Follow',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          if (widget.onTapCamera != null) ...[
            const SizedBox(height: 24),
            GestureDetector(
              onTap: widget.onTapCamera,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: const Icon(IconlyBold.camera,
                    color: Colors.white, size: 28),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
