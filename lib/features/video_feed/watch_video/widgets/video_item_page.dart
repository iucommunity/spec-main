import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';

import 'package:spectraven/common/widgets/video_trimmer/src/video_viewer.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/video_service.dart';

import 'package:spectraven/features/video_feed/watch_video/widgets/comment_sheet.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:spectraven/features/video_feed/watch_video/video_watch_page.dart';
import 'package:flutter/material.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// Controls which action buttons appear on the right side.
enum VideoDisplayMode {
  /// All buttons (avatar, camera, heart, comment, event) — default feed behavior.
  full,
  /// Avatar only — organizer viewing a submission from notification.
  avatarOnly,
  /// Avatar + heart + comment — attendee viewing event video feeds.
  avatarHeartComment,
  /// Heart + comment only — organizer viewing own ad video.
  heartCommentOnly,
  /// No buttons at all — immersive live event viewing.
  liveEventOnly,
}

class VideoItemPage extends StatefulWidget {
  final VideoModel video;
  final bool play;
  final bool showLive;
  final VideoDisplayMode displayMode;
  const VideoItemPage(
      {super.key,
      required this.video,
      required this.play,
      this.showLive = false,
      this.displayMode = VideoDisplayMode.full});

  @override
  _VideoItemPageState createState() => _VideoItemPageState();
}

class _VideoItemPageState extends State<VideoItemPage> {
  bool like = false;
  bool isLiking = true;
  bool following = true;
  bool doFollowing = true;
  bool isHidden = false;
  bool _isTabActive = VideoWatchPage.tabActive.value;

  bool get _showAvatar =>
      widget.displayMode == VideoDisplayMode.full ||
      widget.displayMode == VideoDisplayMode.avatarOnly ||
      widget.displayMode == VideoDisplayMode.avatarHeartComment;

  bool get _showCamera => widget.displayMode == VideoDisplayMode.full;

  bool get _showHeart =>
      widget.displayMode == VideoDisplayMode.full ||
      widget.displayMode == VideoDisplayMode.avatarHeartComment ||
      widget.displayMode == VideoDisplayMode.heartCommentOnly;

  bool get _showComment =>
      widget.displayMode == VideoDisplayMode.full ||
      widget.displayMode == VideoDisplayMode.avatarHeartComment ||
      widget.displayMode == VideoDisplayMode.heartCommentOnly;

  bool get _showEvent => widget.displayMode == VideoDisplayMode.full;

  // For live event immersive mode - hide all buttons
  bool get _hideAllButtons => widget.displayMode == VideoDisplayMode.liveEventOnly;

  void _onTabActiveChanged() {
    if (mounted) {
      setState(() => _isTabActive = VideoWatchPage.tabActive.value);
    }
  }

  @override
  void initState() {
    super.initState();
    VideoWatchPage.tabActive.addListener(_onTabActiveChanged);

    FirebaseFirestore.instance
        .collection('videos')
        .doc(widget.video.id)
        .collection('likes')
        .doc(AuthService.me!.uid)
        .get()
        .then((doc) {
      if (mounted) {
        setState(() {
          isLiking = false;
          like = doc.exists;
        });
      }
    }).onError((e, s) {});
    FirebaseFirestore.instance
        .collection('following')
        .where('follower_id', isEqualTo: AuthService.me!.uid)
        .where('following_id', isEqualTo: widget.video.user.id)
        .limit(1)
        .get()
        .then((snapshot) {
      if (mounted) {
        setState(() {
          doFollowing = false;
          following = snapshot.docs.isNotEmpty;
        });
      }
    });
  }

  @override
  void dispose() {
    VideoWatchPage.tabActive.removeListener(_onTabActiveChanged);
    super.dispose();
  }

  bool get _isReady {
    if (widget.showLive) {
      return widget.video.livePlaybackId != null &&
          widget.video.livePlaybackId!.isNotEmpty;
    }
    return widget.video.playbackId != null &&
        widget.video.playbackId!.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;

    if (!_isReady) {
      return Material(
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Video is still processing...',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Please check back in a moment',
                style: TextStyle(color: Colors.white54, fontSize: 13),
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white38),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Go Back',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Material(
      color: Colors.black,
      child: Stack(children: [
        // Full-screen video player
        Positioned.fill(
          child: VisibilityDetector(
            key: const Key('video-player'),
            onVisibilityChanged: (info) {
              if (mounted) {
                setState(() => isHidden = info.visibleFraction == 0);
              }
            },
            child: VideoViewer(
              playbackId: widget.showLive
                  ? widget.video.livePlaybackId!
                  : widget.video.playbackId!,
              videoId: widget.video.id,
              showLive: widget.showLive,
              shouldPlay: (isHidden || !_isTabActive) ? false : widget.play,
            ),
          ),
        ),

        // Back button
        Positioned(
          left: 12,
          top: MediaQuery.of(context).padding.top + 8,
          child: GestureDetector(
            onTap: () => Navigator.of(context).maybePop(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.4),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back_rounded,
                  color: Colors.white, size: 22),
            ),
          ),
        ),

        // Bottom-left: username + description with fade
        Positioned(
          left: 12,
          right: 80,
          bottom: bottomPad + 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${widget.video.user.firstName} ${widget.video.user.lastName}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (widget.video.description.isNotEmpty) ...[
                const SizedBox(height: 4),
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.white, Colors.white, Colors.transparent],
                    stops: [0.0, 0.6, 1.0],
                  ).createShader(bounds),
                  blendMode: BlendMode.dstIn,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 54),
                    child: Text(
                      widget.video.description,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 13,
                        height: 1.4,
                        shadows: const [
                          Shadow(color: Colors.black, blurRadius: 4),
                        ],
                      ),
                      overflow: TextOverflow.clip,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Right-side action column (hidden for live event immersive mode)
        if (!_hideAllButtons)
          Positioned(
            right: 12,
            bottom: bottomPad + 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Camera button
                if (_showCamera) ...[
                  _buildActionButton(
                    icon: IconlyBold.camera,
                    label: '',
                    color: Colors.white,
                    glowColor: AppColors.primary,
                    onTap: _onTapCamera,
                  ),
                  const SizedBox(height: 18),
                ],

                // Like button
                if (_showHeart) ...[
                  _buildActionButton(
                    icon: like ? IconlyBold.heart : IconlyLight.heart,
                    label: _formatCount(widget.video.totalLikes),
                    color: like ? AppColors.error : Colors.white,
                    glowColor: like ? AppColors.error : null,
                    onTap: onLike,
                  ),
                  const SizedBox(height: 18),
                ],

                // Comment button
                if (_showComment) ...[
                  _buildActionButton(
                    icon: IconlyLight.chat,
                    label: !widget.video.allowComments ||
                            widget.video.totalComments == -1
                        ? '-'
                        : _formatCount(widget.video.totalComments ?? 0),
                    color: Colors.white,
                    onTap: onSeeComments,
                  ),
                ],

                // Mapped event shortcut
                if (_showEvent && widget.video.eventId.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _buildActionButton(
                    icon: IconlyBold.location,
                    label: 'Event',
                    color: Colors.white,
                    onTap: () =>
                        context.push('/explore_events/${widget.video.eventId}'),
                  ),
                ],

                // Profile avatar with follow badge — at the bottom
                if (_showAvatar) ...[
                  const SizedBox(height: 18),
                  GestureDetector(
                    onTap: () =>
                        context.push('/browse_profile/${widget.video.user.id}'),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AvatarWidget(
                          avatarUrl: widget.video.user.avatarUrl,
                          name: widget.video.user.firstName,
                          radius: 24,
                        ),
                        if (widget.video.user.id != AuthService.me!.uid &&
                            !following)
                          Positioned(
                            bottom: -7,
                            left: 0,
                            right: 0,
                            child: GestureDetector(
                              onTap: onFollow,
                              child: Center(
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: AppGradients.primary,
                                    border: Border.all(
                                        color: Colors.black, width: 1.5),
                                  ),
                                  child: const Icon(Icons.add_rounded,
                                      color: Colors.white, size: 14),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
      ]),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    Color? glowColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.12),
              ),
              boxShadow: glowColor != null
                  ? [
                      BoxShadow(
                        color: glowColor.withValues(alpha: 0.3),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          if (label.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  shadows: [
                    Shadow(
                      color: Colors.black,
                      blurRadius: 4,
                    ),
                  ],
                )),
          ],
        ],
      ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
    return count.toString();
  }

  void _onTapCamera() {
    AppHelper.showPopup(context, _buildVideoFeedOption(), onPop: (result) {
      if (result == null) return;
      // Pause the video feed before navigating so the media codec
      // is released and the camera can access hardware resources.
      setState(() => isHidden = true);
      // Delay navigation to the next frame so the popup's Navigator
      // transition finishes and the lock is released.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (result == 'live') {
          context.push('/live_record_setting').then((_) {
            if (mounted) setState(() => isHidden = false);
          });
        } else if (result == 'record') {
          context.push('/record_video').then((_) {
            if (mounted) setState(() => isHidden = false);
          });
        }
      });
    });
  }

  Widget _buildVideoFeedOption() {
    return Column(children: [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context, rootNavigator: true).pop('record'),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            gradient: AppGradients.primary,
            borderRadius: BorderRadius.circular(AppRadii.md),
            boxShadow: AppEffects.glowShadow,
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(IconlyLight.video, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Text('Record a Video',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  )),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context, rootNavigator: true).pop('live'),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.glassFill,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.error,
                ),
              ),
              const SizedBox(width: 10),
              const Text('Go Live',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    letterSpacing: 0.3,
                  )),
            ],
          ),
        ),
      ),
    ]);
  }

  onSeeComments() {
    if (!widget.video.allowComments) {
      AppHelper.showAlert(
          context: context, content: 'This feed does not allow comments');
      return;
    }
    showModalBottomSheet(
        isScrollControlled: true,
        backgroundColor: AppColors.surface,
        context: context,
        useRootNavigator: true,
        builder: (context) => CommentSheet(
            videoId: widget.video.id,
            onCommentAdded: () {
              if (mounted) {
                setState(() {
                  widget.video.totalComments = widget.video.totalComments! + 1;
                });
              }
            }));
  }

  onLike() async {
    if (widget.video.user.id == AuthService.me!.uid) return;
    if (isLiking) return;
    isLiking = true;
    try {
      await VideoService.likeVideo(widget.video.id);
      if (mounted) {
        setState(() {
          like = !like;
          widget.video.totalLikes = widget.video.totalLikes + (like ? 1 : -1);
        });
      }
    } catch (e) {
      debugPrint(e.toString());
    } finally {
      isLiking = false;
    }
  }

  onFollow() async {
    if (doFollowing) return;
    doFollowing = true;
    try {
      await FirebaseFirestore.instance.collection('following').add({
        'follower_id': AuthService.me!.uid,
        'following_id': widget.video.user.id,
        'created_at': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        setState(() {
          following = true;
        });
      }
    } catch (e) {
      debugPrint(e.toString());
    } finally {
      doFollowing = false;
    }
  }
}
