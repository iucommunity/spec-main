import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_item_page.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_list_item.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:preload_page_view/preload_page_view.dart';

class MyVideoPage extends StatefulWidget {
  final VoidCallback? onTapCamera;
  const MyVideoPage({super.key, this.onTapCamera});

  @override
  _MyVideoPageState createState() => _MyVideoPageState();
}

class _MyVideoPageState extends State<MyVideoPage> {
  PreloadPageController controller = PreloadPageController();
  DocumentSnapshot? lastDoc;
  List<VideoModel> videos = [];
  Map<VideoModel, bool> selected = {};
  int currentPage = 0;
  bool isLoading = false;
  bool isInitialized = false;
  bool isSelectionMode = false;
  loadVideos() async {
    if (isLoading) return;
    isLoading = true;
    try {
      Query query = FirebaseFirestore.instance
          .collection('videos')
          .where(Filter.and(Filter('user.id', isEqualTo: AuthService.me!.uid),
              Filter('video_status', isEqualTo: 'ready')))
          .orderBy('score', descending: true)
          .orderBy('created_at', descending: true)
          .limit(10);
      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc!);
      }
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
      debugPrint('Failed to load videos $e');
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
    return Container(
        padding: EdgeInsets.fromLTRB(
            16, MediaQuery.of(context).padding.top + 110, 16, 16),
        child: Column(children: [
          if (isSelectionMode)
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              IconButton(
                  onPressed: () {
                    setState(() {
                      isSelectionMode = false;
                    });
                  },
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.white)),
              IconButton(
                  onPressed: () async {
                    final selectedVideos =
                        selected.entries.where((entry) => entry.value);
                    if (selectedVideos.isEmpty) {
                      AppHelper.showAlert(
                          context: context,
                          content: 'Select at least one video');
                      return;
                    }
                    if (await AppHelper.showAlert(
                            context: context,
                            content:
                                'Do you really want to delete these videos?',
                            barrierDismissible: false) ==
                        "OK") {
                      AppHelper.setShowLoading(true);
                      try {
                        final batch = FirebaseFirestore.instance.batch();
                        for (var video in selectedVideos) {
                          batch.delete(FirebaseFirestore.instance
                              .collection('videos')
                              .doc(video.key.id));
                        }
                        await batch.commit();
                        for (final entry in selectedVideos) {
                          videos.remove(entry.key);
                        }
                        setState(() {
                          isSelectionMode = false;
                        });
                      } catch (e) {
                        AppHelper.showAlert(
                            context: context,
                            content: 'Failed to delete videos');
                      } finally {
                        AppHelper.setShowLoading(false);
                      }
                    }
                  },
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: AppColors.error))
            ]),
          Expanded(
              child: RefreshIndicator.adaptive(
                  color: AppColors.primary,
                  onRefresh: () async {
                    setState(() {
                      isInitialized = false;
                      videos.clear();
                      lastDoc = null;
                    });
                    await loadVideos();
                  },
                  child: videos.isEmpty && isInitialized
                      ? _buildEmptyState()
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          itemCount: videos.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 16),
                          itemBuilder: (context, index) =>
                              AnimatedListItem(
                              index: index,
                              child: Row(spacing: 8, children: [
                                if (isSelectionMode)
                                  Checkbox(
                                      activeColor: AppColors.primary,
                                      checkColor: Colors.white,
                                      side: const BorderSide(
                                          color: AppColors.textSecondary),
                                      value: selected[videos[index]] ?? false,
                                      onChanged: (val) {
                                        setState(() {
                                          selected[videos[index]] =
                                              !(selected[videos[index]] ??
                                                  false);
                                        });
                                      }),
                                Expanded(
                                    child: GestureDetector(
                                        onLongPress: () {
                                          setState(() {
                                            isSelectionMode = true;
                                          });
                                        },
                                        child: GestureDetector(
                                            onTap: () async {
                                              if (isSelectionMode) return;
                                              await showModalBottomSheet(
                                                  context: context,
                                                  isScrollControlled: true,
                                                  useRootNavigator: true,
                                                  backgroundColor:
                                                      Colors.black,
                                                  builder: (context) =>
                                                      VideoItemPage(
                                                          video: videos[index],
                                                          play: true));
                                              if (mounted) setState(() {});
                                            },
                                            behavior:
                                                HitTestBehavior.translucent,
                                            child: VideoListItem(
                                                video: videos[index]))))
                              ])))))
        ]));
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_rounded, size: 48, color: AppColors.textMuted),
          const SizedBox(height: 12),
          const Text(
            'You Haven\'t Uploaded Any Videos Yet.',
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
