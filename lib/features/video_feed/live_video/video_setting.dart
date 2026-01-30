import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/helpers/app_helper.dart';

import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/contact_model.dart';
import 'package:spectraven/core/models/event_model.dart';

import 'package:spectraven/features/video_feed/upload_video/event_select_modal/event_select_modal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class LiveVideoSetting extends StatefulWidget {
  const LiveVideoSetting({super.key});
  @override
  LiveVideoSettingState createState() => LiveVideoSettingState();
}

class LiveVideoSettingState extends State<LiveVideoSetting> {
  late TextEditingController descriptionController;
  bool allowComments = true;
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
    return GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.opaque,
        child: CupertinoPageScaffold(
            navigationBar: CupertinoNavigationBar(
              middle: const Text("Live Streaming Setting"),
            ),
            child: SafeArea(
                child: Padding(
              padding: EdgeInsetsGeometry.all(24),
              child: Column(children: [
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
                          AppHelper.showPopup(context, const EventSelectModal(),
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
                                activeTrackColor: ColorConstants.primaryBlue,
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
                    child: ActionButton(
                        buttonText: 'Go To Live Streaming',
                        onPressed: onFinish))
              ]),
            ))));
  }

  onFinish() async {
    if (descriptionController.text.isEmpty) {
      AppHelper.showAlert(
          context: context, content: 'Please write down some description');
      return;
    }
    final temp = ["everyone", "followers", "private"];
    context.push('/live_record', extra: {
      'setting': {
        'description': descriptionController.text,
        'allowComments': allowComments,
        'whoCanSee': temp[setting['privacyOption']],
        'allowedUsers': List<ContactModel>.from(setting['allowedUsers'])
            .map((contact) => contact.id)
            .toList(),
        'eventId': attachedEvent?.id
      }
    });
  }
}
