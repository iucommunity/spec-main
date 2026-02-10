import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/helpers/app_helper.dart';

import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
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
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.opaque,
      child: AppScaffold(
        body: SafeArea(
          child: Column(children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(children: [
                GestureDetector(
                  onTap: () => context.pop(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.glassFill,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.glassBorder),
                    ),
                    child: const Icon(Icons.arrow_back_rounded,
                        color: Colors.white, size: 22),
                  ),
                ),
                const SizedBox(width: 12),
                const Text('Live Streaming',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    )),
              ]),
            ),
            const SizedBox(height: 24),

            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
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
                  const SizedBox(height: 24),
                  Divider(color: AppColors.glassBorder, height: 1),
                  const SizedBox(height: 16),

                  // Attach Event
                  _buildSettingRow(
                    icon: IconlyLight.paper_negative,
                    label: attachedEvent == null
                        ? 'Attach Event'
                        : 'Attached (${attachedEvent!.name})',
                    onTap: () {
                      if (FocusScope.of(context).hasFocus) {
                        FocusScope.of(context).unfocus();
                      } else {
                        AppHelper.showPopup(context, const EventSelectModal(),
                            onPop: (data) {
                          if (mounted) {
                            setState(() => attachedEvent = data);
                          }
                        });
                      }
                    },
                    trailing: attachedEvent != null
                        ? GestureDetector(
                            onTap: () =>
                                setState(() => attachedEvent = null),
                            child: const Icon(Icons.close_rounded,
                                color: AppColors.textMuted, size: 18),
                          )
                        : null,
                  ),
                  const SizedBox(height: 4),

                  // Allow Comments
                  _buildSettingRow(
                    icon: IconlyLight.chat,
                    label: 'Allow Comments',
                    trailing: SizedBox(
                      height: 24,
                      child: CupertinoSwitch(
                        activeTrackColor: AppColors.primary,
                        value: allowComments,
                        onChanged: (val) =>
                            setState(() => allowComments = val),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Privacy Settings
                  _buildSettingRow(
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
                    trailing: const Icon(Icons.chevron_right_rounded,
                        color: AppColors.textMuted, size: 22),
                  ),
                ]),
              ),
            ),

            // Go Live button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: GestureDetector(
                onTap: onFinish,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: AppGradients.primary,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    boxShadow: AppEffects.glowShadow,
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
                      const Text('Go To Live Streaming',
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
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildSettingRow({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(children: [
          Icon(icon, color: AppColors.textSecondary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis),
          ),
          if (trailing != null) trailing,
        ]),
      ),
    );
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
