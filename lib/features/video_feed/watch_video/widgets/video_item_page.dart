import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';

import 'package:spectraven/common/widgets/video_trimmer/src/video_viewer.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/user_service.dart';
import 'package:spectraven/core/services/video_service.dart';

import 'package:spectraven/features/my_events/invitations/widget/custom_badge.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/comment_sheet.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:flutter/material.dart';
import 'package:visibility_detector/visibility_detector.dart';

class VideoItemPage extends StatefulWidget {
  final VideoModel video;
  final bool play;
  final bool showLive;
  const VideoItemPage(
      {super.key,
      required this.video,
      required this.play,
      this.showLive = false});

  @override
  _VideoItemPageState createState() => _VideoItemPageState();
}

class _VideoItemPageState extends State<VideoItemPage> {
  bool like = false;
  bool isLiking = true;
  bool following = true;
  bool doFollowing = true;
  bool isHidden = false;
  @override
  void initState() {
    super.initState();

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
  Widget build(BuildContext context) {
    return Container(
        color: ColorConstants.backgroundColor,
        child: Stack(children: [
          VisibilityDetector(
              key: Key('video-player'),
              onVisibilityChanged: (info) {
                if (info.visibleFraction == 0) {
                  if (mounted) {
                    setState(() {
                      isHidden = true;
                    });
                  }
                } else {
                  if (mounted) {
                    setState(() {
                      isHidden = false;
                    });
                  }
                }
              },
              child: VideoViewer(
                  playbackId: widget.showLive
                      ? widget.video.livePlaybackId!
                      : widget.video.playbackId!,
                  videoId: widget.video.id,
                  showLive: widget.showLive,
                  shouldPlay: isHidden ? false : widget.play)),
          Positioned(
              top: MediaQuery.of(context).padding.top + 120,
              left: 16,
              child: GestureDetector(
                  onTap: () {
                    context.push('/explore_events/${widget.video.eventId}');
                  },
                  child: Column(spacing: 8, children: [
                    if (widget.video.videoStatus == 'live_active')
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 6, 20, 7),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            gradient: const LinearGradient(colors: [
                              Color(0xFF0038F5),
                              ColorConstants.primaryPurple
                            ])),
                        child: Row(spacing: 2, children: [
                          Padding(
                              padding: const EdgeInsets.all(5.47),
                              child: Container(
                                  width: 3.06,
                                  height: 3.06,
                                  decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white))),
                          Text("Live", style: TextStyles.s13w500)
                        ]),
                      ),
                    if (widget.video.eventId.isNotEmpty)
                      Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                              color: const Color(0x8C232323),
                              borderRadius: BorderRadius.circular(8),
                              border:
                                  Border.all(color: const Color(0x1AEAECED))),
                          child: Row(spacing: 2.5, children: [
                            Icon(IconlyLight.location),
                            Text("Mapped Event", style: TextStyles.s13w500)
                          ]))
                  ]))),
          Positioned(
              bottom: 120,
              left: 16,
              right: 16,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            AvatarWidget(
                                avatarUrl: widget.video.user.avatarUrl,
                                name: widget.video.user.firstName,
                                radius: 16),
                            const SizedBox(width: 8),
                            Text(
                                '${widget.video.user.firstName} ${widget.video.user.lastName}',
                                style: TextStyles.label),
                            const SizedBox(width: 12),
                            if (widget.video.user.id != AuthService.me!.uid &&
                                !following)
                              GestureDetector(
                                  onTap: onFollow,
                                  child: const CustomBadge(
                                    label: 'Follow',
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    radius: 8,
                                    isActive: true,
                                  ))
                          ]),
                      const SizedBox(height: 4),
                      Text(widget.video.description, style: TextStyles.label)
                    ])),
                const SizedBox(width: 16),
                Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  GestureDetector(
                    onTap: onLike,
                    child: Icon(like ? IconlyBold.heart : IconlyLight.heart),
                  ),
                  Text(widget.video.totalLikes.toString(),
                      style: TextStyles.labelSmall),
                  const SizedBox(height: 12),
                  GestureDetector(
                      onTap: onSeeComments, child: Icon(IconlyLight.chat)),
                  Text(
                      !widget.video.allowComments ||
                              widget.video.totalComments == -1
                          ? '-'
                          : widget.video.totalComments!.toString(),
                      style: TextStyles.labelSmall)
                ])
              ]))
        ]));
  }

  onSeeComments() {
    if (!widget.video.allowComments) {
      AppHelper.showAlert(
          context: context, content: 'This feed does not allow comments');
      return;
    }
    showModalBottomSheet(
        isScrollControlled: true,
        backgroundColor: ColorConstants.backgroundColor,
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
      print(e);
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
