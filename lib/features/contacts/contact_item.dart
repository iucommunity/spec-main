import 'package:flutter/material.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class ContactItem extends StatelessWidget {
  const ContactItem(
      {super.key,
      required this.avatarUrl,
      required this.firstName,
      required this.lastName,
      this.trailing});
  final String avatarUrl;
  final String firstName;
  final String lastName;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      AvatarWidget(avatarUrl: avatarUrl, name: firstName),
      const SizedBox(width: 16),
      Text('$firstName $lastName', style: TextStyles.button),
      const Spacer(),
      if (trailing != null) trailing!,
      // IconButton(onPressed: () {
      //   context.push('/')
      // }, icon: Icon(IconlyLight.message))
    ]);
  }
}
