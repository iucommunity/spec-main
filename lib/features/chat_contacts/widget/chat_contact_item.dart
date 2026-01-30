import 'package:cached_network_image/cached_network_image.dart';

import 'package:flutter/material.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class ChatContactItem extends StatelessWidget {
  final String senderName;
  final bool showBadge;
  final String? messagePreview;
  final String? avatarUrl;
  final int? unreadCount;

  const ChatContactItem({
    super.key,
    required this.senderName,
    this.unreadCount,
    this.messagePreview,
    this.avatarUrl,
    this.showBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(spacing: 16, children: [
      AvatarWidget(avatarUrl: avatarUrl, name: senderName, radius: 26),
      Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(senderName, style: TextStyles.text),
            if (messagePreview != null)
              Text(messagePreview!,
                  style:
                      TextStyles.s13w400.copyWith(color: ColorConstants.hint))
          ]),
      const Spacer(),
      if (showBadge && unreadCount! > 0)
        CircleAvatar(
          radius: 12.0,
          backgroundColor: const Color(0xffFF1DA5),
          child: Text('$unreadCount', style: TextStyles.buttonSmall),
        )
    ]);
  }
}
