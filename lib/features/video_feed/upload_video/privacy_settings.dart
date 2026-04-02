import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/core/models/contact_model.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/design/widgets/glass_card.dart';
import 'package:spectraven/features/video_feed/upload_video/contact_select.dart';
import 'package:flutter/material.dart';

class PrivacySettings extends StatefulWidget {
  final Map setting;
  const PrivacySettings({super.key, required this.setting});

  @override
  _PrivacySettingsState createState() => _PrivacySettingsState();
}

class _PrivacySettingsState extends State<PrivacySettings> {
  late List<ContactModel> allowed;

  @override
  void initState() {
    super.initState();
    allowed = (widget.setting['allowedUsers'] as List<ContactModel>?) ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: const GlassAppBar(title: 'Privacy Settings'),
        body: SafeArea(
            child: Padding(
                padding: AppSpacing.screenPadding,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Who can view this post',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _buildPrivacyOption(
                        title: 'Everyone',
                        subtitle: 'Default',
                        value: 0,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _buildPrivacyOption(
                        title: 'Followers Only',
                        subtitle: 'Followers that you follow back',
                        value: 1,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      GlassCardLite(
                          borderRadius: AppRadii.md,
                          padding: const EdgeInsets.all(16),
                          child: Column(children: [
                            Row(children: [
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    const Text('Custom List',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textPrimary,
                                        )),
                                    const SizedBox(height: 6),
                                    GestureDetector(
                                        onTap: () {
                                          AppHelper.showPopup(
                                              context, const ContactSelect(),
                                              onPop: (val) {
                                            if (val != null) {
                                              setState(() {
                                                final temp = List.of(allowed);
                                                temp.addAll(val);
                                                allowed = widget
                                                        .setting['allowedUsers'] =
                                                    Set<ContactModel>.from(temp)
                                                        .toList();
                                              });
                                            }
                                          });
                                        },
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.add_rounded,
                                                color: AppColors.primary,
                                                size: 16),
                                            const SizedBox(width: 4),
                                            Text('Add People',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                  color: AppColors.primary,
                                                )),
                                          ],
                                        )),
                                  ])),
                              SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: Radio<int>(
                                      value: 2,
                                      activeColor: AppColors.primary,
                                      fillColor:
                                          WidgetStateProperty.resolveWith(
                                              (states) => states.contains(
                                                      WidgetState.selected)
                                                  ? AppColors.primary
                                                  : AppColors.textMuted),
                                      groupValue:
                                          widget.setting['privacyOption'],
                                      onChanged: (val) {
                                        setState(() {
                                          widget.setting['privacyOption'] =
                                              val!;
                                        });
                                      }))
                            ]),
                            if (allowed.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              const Divider(
                                  color: AppColors.divider, height: 1),
                              const SizedBox(height: 12),
                              ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxHeight: 300),
                                  child: ListView.separated(
                                      padding: EdgeInsets.zero,
                                      itemCount: allowed.length,
                                      shrinkWrap: true,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(height: 8),
                                      itemBuilder: (context, index) {
                                        final contact = allowed[index];
                                        return Row(children: [
                                          AvatarWidget(
                                            avatarUrl: contact.avatarUrl,
                                            name:
                                                '${contact.firstName} ${contact.lastName}',
                                            radius: 18,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                              child: Text(
                                            '${contact.firstName} ${contact.lastName}',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.textPrimary,
                                            ),
                                          )),
                                          GestureDetector(
                                              onTap: () {
                                                setState(() {
                                                  allowed.removeAt(index);
                                                });
                                              },
                                              child: const Icon(
                                                  Icons.close_rounded,
                                                  color: AppColors.textMuted,
                                                  size: 18))
                                        ]);
                                      })),
                            ]
                          ]))
                    ]))));
  }

  Widget _buildPrivacyOption({
    required String title,
    required String subtitle,
    required int value,
  }) {
    final isSelected = widget.setting['privacyOption'] == value;
    return GlassCardLite(
        borderRadius: AppRadii.md,
        padding: const EdgeInsets.all(16),
        shadows: isSelected ? AppEffects.glowShadow : null,
        child: Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: isSelected
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    )),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    )),
              ])),
          SizedBox(
              width: 24,
              height: 24,
              child: Radio<int>(
                  value: value,
                  activeColor: AppColors.primary,
                  fillColor: WidgetStateProperty.resolveWith((states) =>
                      states.contains(WidgetState.selected)
                          ? AppColors.primary
                          : AppColors.textMuted),
                  groupValue: widget.setting['privacyOption'],
                  onChanged: (val) {
                    setState(() {
                      widget.setting['privacyOption'] = val!;
                    });
                  }))
        ]));
  }
}
