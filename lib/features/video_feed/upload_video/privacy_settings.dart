import 'package:flutter/cupertino.dart';
import 'package:spectraven/common/helpers/app_helper.dart';

import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/contact_model.dart';
import 'package:spectraven/features/video_feed/upload_video/contact_select.dart';
import 'package:spectraven/features/chat_contacts/widget/chat_contact_item.dart';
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
    allowed = widget.setting['allowedUsers'] as List<ContactModel>;
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          middle: Text("Privacy Settings"),
        ),
        child: SafeArea(
            child: Padding(
                padding: EdgeInsetsGeometry.fromLTRB(24, 24, 24, 0),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          textAlign: TextAlign.start,
                          "Who can view this post",
                          style: TextStyles.textBold),
                      const SizedBox(height: 16),
                      Card.outlined(
                          color: ColorConstants.backgroundColor,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          elevation: 5,
                          child: Padding(
                              padding: EdgeInsetsGeometry.all(16),
                              child: Row(children: [
                                Text("Everyone", style: TextStyles.field),
                                const SizedBox(width: 4),
                                Text("(Default)",
                                    style: TextStyles.s13w400
                                        .copyWith(color: ColorConstants.hint)),
                                const Spacer(),
                                SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CupertinoRadio(
                                        value: 0,
                                        activeColor: ColorConstants.primaryBlue,
                                        groupValue:
                                            widget.setting['privacyOption'],
                                        onChanged: (val) {
                                          setState(() {
                                            widget.setting['privacyOption'] =
                                                val!;
                                          });
                                        }))
                              ]))),
                      const SizedBox(height: 8),
                      Card.outlined(
                          color: ColorConstants.backgroundColor,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          elevation: 5,
                          child: Padding(
                              padding: EdgeInsetsGeometry.all(16),
                              child: Row(children: [
                                Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text("Followers Only",
                                          style: TextStyles.field),
                                      const SizedBox(height: 8),
                                      Text("Followers that you follow back",
                                          style: TextStyles.s13w400.copyWith(
                                              color: ColorConstants.hint)),
                                    ]),
                                const Spacer(),
                                SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CupertinoRadio(
                                        value: 1,
                                        activeColor: ColorConstants.primaryBlue,
                                        groupValue:
                                            widget.setting['privacyOption'],
                                        onChanged: (val) {
                                          setState(() {
                                            widget.setting['privacyOption'] =
                                                val!;
                                          });
                                        }))
                              ]))),
                      const SizedBox(height: 8),
                      Card.outlined(
                          color: ColorConstants.backgroundColor,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          elevation: 5,
                          child: Padding(
                              padding: EdgeInsetsGeometry.all(16),
                              child: Column(children: [
                                Row(children: [
                                  Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text("Custom List",
                                            style: TextStyles.field),
                                        const SizedBox(height: 8),
                                        GestureDetector(
                                            onTap: () {
                                              AppHelper.showPopup(context,
                                                  const ContactSelect(),
                                                  onPop: (val) {
                                                if (val != null) {
                                                  setState(() {
                                                    final temp =
                                                        List.of(allowed);
                                                    temp.addAll(val);
                                                    allowed = widget.setting[
                                                            'allowedUsers'] =
                                                        Set<ContactModel>.from(
                                                                temp)
                                                            .toList();
                                                  });
                                                }
                                              });
                                            },
                                            child: Text("Add People",
                                                style: TextStyles.s13w400
                                                    .copyWith(
                                                        color: ColorConstants
                                                            .primaryBlue,
                                                        decoration:
                                                            TextDecoration
                                                                .underline,
                                                        decorationColor:
                                                            ColorConstants
                                                                .primaryBlue))),
                                      ]),
                                  const Spacer(),
                                  SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CupertinoRadio(
                                          value: 2,
                                          activeColor:
                                              ColorConstants.primaryBlue,
                                          groupValue:
                                              widget.setting['privacyOption'],
                                          onChanged: (val) {
                                            setState(() {
                                              widget.setting['privacyOption'] =
                                                  val!;
                                            });
                                          }))
                                ]),
                                const SizedBox(height: 16),
                                ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxHeight: 400),
                                    child: ListView.builder(
                                        padding: EdgeInsets.zero,
                                        itemCount: allowed.length,
                                        shrinkWrap: true,
                                        itemBuilder: (context, index) {
                                          return Padding(
                                              padding: const EdgeInsets.only(
                                                  bottom: 8),
                                              child: ChatContactItem(
                                                  senderName:
                                                      '${allowed[index].firstName} ${allowed[index].lastName}',
                                                  showBadge: false));
                                        }))
                              ])))
                    ]))));
  }
}
