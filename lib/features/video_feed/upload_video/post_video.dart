import 'dart:ui';

import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/helpers/app_helper.dart';

import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/video_service.dart';
import 'package:spectraven/core/models/contact_model.dart';
import 'package:spectraven/core/models/event_model.dart';

import 'package:spectraven/features/video_feed/upload_video/event_select_modal/event_select_modal.dart';
import 'package:spectraven/features/video_feed/upload_video/my_upchunk.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_upchunk/flutter_upchunk.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';

class PostVideo extends StatefulWidget {
  final String videoPath;
  const PostVideo({super.key, required this.videoPath});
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
  @override
  void initState() {
    super.initState();
    descriptionController = TextEditingController();
  }

  @override
  void dispose() {
    super.dispose();
    descriptionController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          middle: const Text("Post Video"),
        ),
        child: SafeArea(
            child: Padding(
                padding: EdgeInsetsGeometry.all(24),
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
                      const Divider(height: 48),
                      GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () async {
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
                          child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Row(spacing: 10, children: [
                                Icon(IconlyLight.paper_negative),
                                Text(
                                    attachedEvent == null
                                        ? "Attach Event"
                                        : "Attached(${attachedEvent!.name})",
                                    style: TextStyles.field),
                                if (attachedEvent != null)
                                  GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          setState(() {
                                            attachedEvent = null;
                                          });
                                        });
                                      },
                                      child: const Icon(Icons.close,
                                          color: Colors.white))
                              ]))),
                      const SizedBox(height: 8),
                      Padding(
                          padding: const EdgeInsets.all(8),
                          child: Row(spacing: 10, children: [
                            Icon(IconlyLight.document),
                            Text("Allow Comments", style: TextStyles.field),
                            const Spacer(),
                            SizedBox(
                                height: 24,
                                child: CupertinoSwitch(
                                    activeTrackColor:
                                        ColorConstants.primaryBlue,
                                    value: allowComments,
                                    onChanged: (val) {
                                      setState(() {
                                        allowComments = val;
                                      });
                                    }))
                          ])),
                      const SizedBox(height: 8),
                      GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () async {
                            if (FocusScope.of(context).hasFocus) {
                              FocusScope.of(context).unfocus();
                            } else {
                              context.push('/post_video/privacy_setting',
                                  extra: {'setting': setting});
                            }
                          },
                          child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  spacing: 10,
                                  children: [
                                    Icon(IconlyLight.lock),
                                    Text("Privacy Settings",
                                        style: TextStyles.field),
                                    const Spacer(),
                                    const Icon(Icons.keyboard_arrow_right,
                                        color: Color(0xffEAECED))
                                  ]))),
                      const SizedBox(height: 8),
                    ]))),
                    SizedBox(
                        width: double.infinity,
                        child:
                            ActionButton(buttonText: 'Post', onPressed: onPost))
                  ]),
                  if (showUploadProgress)
                    Center(
                        child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                            child: CircularPercentIndicator(
                                progressColor: ColorConstants.primaryBlue,
                                percent: progress / 100,
                                radius: 30)))
                ]))));
  }

  onPost() async {
    if (descriptionController.text.isEmpty) {
      AppHelper.showAlert(
          context: context, content: 'Please write down some description');
    } else {
      AppHelper.setShowLoading(true);
      try {
        final temp = ["everyone", "followers", "private"];
        final result = await VideoService.createVideo(
            eventId: attachedEvent?.id,
            descriptionController.text,
            allowComments,
            temp[setting['privacyOption']],
            allowedUsers: List<ContactModel>.from(setting['allowedUsers'])
                .map((contact) => contact.id)
                .toList());
        AppHelper.setShowLoading(false);
        setState(() {
          showUploadProgress = true;
        });
        print(result['uploadUrl']);
        final upchunk = MyUpChunk(
            chunkSize: 1024,
            endPoint: result['uploadUrl'],
            file: XFile(widget.videoPath),
            onSuccess: () {
              setState(() {
                showUploadProgress = false;
              });
              AppHelper.showAlert(
                  context: context, content: 'Successfully posted');
              AppHelper.popAllAndPush(context);
            },
            onError: (message, chunk, attempts) {
              setState(() {
                showUploadProgress = false;
              });
              print('---error ${message}');
              AppHelper.showAlert(
                  context: context, content: 'Failed to upload video');
            },
            onAttemptFailure: (message, chunkNumber, attemptsLeft) {
              print('---attempfailure ${message}');
            },
            onProgress: (val) {
              print(progress);
              setState(() {
                progress = val;
              });
            });
        await upchunk.startUpload();
      } catch (e) {
        AppHelper.setShowLoading(false);
        print(e);
        AppHelper.showAlert(context: context, content: 'Failed to post');
      }
    }
  }
}
