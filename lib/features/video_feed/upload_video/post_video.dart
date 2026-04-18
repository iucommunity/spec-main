import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/components/new/my_input.dart';

import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/video_service.dart';
import 'package:spectraven/core/models/contact_model.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/design/widgets/glass_card.dart';
import 'package:spectraven/design/widgets/primary_cta_button.dart';

import 'package:spectraven/features/video_feed/upload_video/event_select_modal/event_select_modal.dart';
import 'package:spectraven/features/video_feed/upload_video/my_upchunk.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_upchunk/flutter_upchunk.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';

class PostVideo extends StatefulWidget {
  final String videoPath;
  final String? eventId;
  final String? eventName;
  const PostVideo({
    super.key,
    required this.videoPath,
    this.eventId,
    this.eventName,
  });
  @override
  PostVideoState createState() => PostVideoState();
}

class PostVideoState extends State<PostVideo> {
  late TextEditingController descriptionController;
  bool allowComments = true;
  bool showUploadProgress = false;
  Map setting = {'privacyOption': 0, 'allowedUsers': <ContactModel>[]};
  double progress = 0;
  EventModel? attachedEvent;
  bool isPosting = false;
  bool _eventLocked = false;

  @override
  void initState() {
    super.initState();
    descriptionController = TextEditingController();
    if (widget.eventId != null) {
      _eventLocked = true;
      _loadPreAttachedEvent();
    }
  }

  Future<void> _loadPreAttachedEvent() async {
    final doc = await FirebaseFirestore.instance
        .collection('events')
        .doc(widget.eventId)
        .get();
    if (doc.exists && mounted) {
      setState(() {
        attachedEvent = EventModel.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      });
    }
  }

  @override
  void dispose() {
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: const GlassAppBar(title: 'Post Video'),
        body: SafeArea(
            child: Padding(
                padding: AppSpacing.screenPadding,
                child: Stack(children: [
                  Column(children: [
                    Expanded(
                        child: SingleChildScrollView(
                            child: Column(children: [
                      MyInput(
                        label: 'DESCRIPTION',
                        multiline: true,
                        minLines: 3,
                        maxLines: 8,
                        placeholder: 'Describe your video feed',
                        controller: descriptionController,
                        keyboardType: TextInputType.multiline,
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      Divider(color: AppColors.divider, height: 1),
                      const SizedBox(height: AppSpacing.xxl),
                      if (_eventLocked)
                        _buildOptionRow(
                          icon: IconlyLight.paper_negative,
                          label: attachedEvent != null
                              ? 'Event: ${attachedEvent!.name}'
                              : 'Loading event...',
                        )
                      else
                        _buildOptionRow(
                          icon: IconlyLight.paper_negative,
                          label: attachedEvent == null
                              ? 'Attach Event'
                              : 'Attached (${attachedEvent!.name})',
                          onTap: () {
                            if (FocusScope.of(context).hasFocus) {
                              FocusScope.of(context).unfocus();
                            } else {
                              AppHelper.showPopup(
                                  context, const EventSelectModal(),
                                  onPop: (data) {
                                if (mounted) {
                                  setState(() {
                                    attachedEvent = data;
                                  });
                                }
                              });
                            }
                          },
                          trailing: attachedEvent != null
                              ? GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      attachedEvent = null;
                                    });
                                  },
                                  child: const Icon(Icons.close_rounded,
                                      color: AppColors.textMuted, size: 20))
                              : const Icon(Icons.keyboard_arrow_right_rounded,
                                  color: AppColors.textMuted, size: 22),
                        ),
                      const SizedBox(height: AppSpacing.sm),
                      _buildOptionRow(
                        icon: IconlyLight.chat,
                        label: 'Allow Comments',
                        trailing: SizedBox(
                            height: 24,
                            child: CupertinoSwitch(
                                activeTrackColor: AppColors.primary,
                                value: allowComments,
                                onChanged: (val) {
                                  setState(() {
                                    allowComments = val;
                                  });
                                })),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _buildOptionRow(
                        icon: IconlyLight.lock,
                        label: 'Privacy Settings',
                        onTap: () {
                          if (FocusScope.of(context).hasFocus) {
                            FocusScope.of(context).unfocus();
                          } else {
                            context.push('/post_video/privacy_setting',
                                extra: {'setting': setting});
                          }
                        },
                        trailing: const Icon(Icons.keyboard_arrow_right_rounded,
                            color: AppColors.textMuted, size: 22),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ]))),
                    SizedBox(
                        width: double.infinity,
                        child: PrimaryCTAButton(
                          text: 'Post',
                          isLoading: isPosting,
                          onPressed: onPost,
                        ))
                  ]),
                  if (showUploadProgress)
                    Center(
                        child: ClipRRect(
                            borderRadius: AppRadii.cardBorder,
                            child: BackdropFilter(
                                filter:
                                    ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                child: Container(
                                    padding: const EdgeInsets.all(
                                        AppSpacing.xxxl),
                                    decoration: BoxDecoration(
                                      color: AppColors.glassFill,
                                      borderRadius: AppRadii.cardBorder,
                                      border: Border.all(
                                          color: AppColors.glassBorder),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CircularPercentIndicator(
                                          progressColor: AppColors.primary,
                                          backgroundColor:
                                              AppColors.glassBorder,
                                          percent: progress / 100,
                                          radius: 30,
                                          lineWidth: 4,
                                          center: Text(
                                            '${progress.toInt()}%',
                                            style: const TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(
                                            height: AppSpacing.lg),
                                        const Text(
                                          'Uploading...',
                                          style: TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    )))))
                ]))));
  }

  Widget _buildOptionRow({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: onTap,
        child: GlassCardLite(
            borderRadius: AppRadii.md,
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(children: [
              Icon(icon, size: 20, color: AppColors.icon),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis)),
              if (trailing != null) trailing,
            ])));
  }

  onPost() async {
    if (descriptionController.text.isEmpty) {
      AppHelper.showAlert(
          context: context, content: 'Please write down some description');
    } else {
      AppHelper.setShowLoading(true);
      try {
        final temp = ["everyone", "followers", "private"];
        final result = await VideoService.uploadVideo(
            descriptionController.text,
            allowComments,
            temp[setting['privacyOption']],
            allowedUsers: List<ContactModel>.from(setting['allowedUsers'])
                .map((contact) => contact.id)
                .toList(),
            eventId: attachedEvent?.id,
            type: attachedEvent != null ? 'feed' : 'promotional');
        AppHelper.setShowLoading(false);
        setState(() {
          showUploadProgress = true;
        });
        final upchunk = MyUpChunk(
            chunkSize: 1024,
            endPoint: result['uploadUrl'],
            file: XFile(widget.videoPath),
            onSuccess: () async {
              setState(() {
                showUploadProgress = false;
              });
              if (attachedEvent != null) {
                final isOrganizer =
                    attachedEvent!.userId == AuthService.me?.uid;
                if (!isOrganizer) {
                  await AppHelper.showAlert(
                    context: context,
                    content:
                        'This video is waiting for approval by the organizer. If approved, other users will be able to view it.',
                  );
                  if (mounted) {
                    AppHelper.popAllAndPush(context,
                        route: '/explore_events/${attachedEvent!.id}');
                  }
                } else {
                  await AppHelper.showAlert(
                    context: context,
                    content: 'Successfully posted',
                  );
                  if (mounted) {
                    AppHelper.popAllAndPush(context,
                        route: '/my_events/${attachedEvent!.id}');
                  }
                }
              } else {
                AppHelper.showAlert(
                    context: context, content: 'Successfully posted');
                AppHelper.popAllAndPush(context);
              }
            },
            onError: (message, chunk, attempts) {
              setState(() {
                showUploadProgress = false;
              });
              debugPrint('Upload error: $message');
              AppHelper.showAlert(
                  context: context, content: 'Failed to upload video');
            },
            onAttemptFailure: (message, chunkNumber, attemptsLeft) {
              debugPrint('Upload attempt failure: $message');
            },
            onProgress: (val) {
              setState(() {
                progress = val;
              });
            });
        await upchunk.startUpload();
      } catch (e) {
        AppHelper.setShowLoading(false);
        debugPrint('Post video error: $e');
        AppHelper.showAlert(context: context, content: 'Failed to post');
      }
    }
  }
}
