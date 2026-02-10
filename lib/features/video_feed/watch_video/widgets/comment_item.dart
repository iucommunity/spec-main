import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/core/models/comment_model.dart';
import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;

class CommentItem extends StatelessWidget {
  final CommentModel comment;
  const CommentItem({super.key, required this.comment});

  @override
  Widget build(BuildContext context) {
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AvatarWidget(
              avatarUrl: comment.user.avatarUrl,
              name: comment.user.firstName,
              radius: 16),
          const SizedBox(width: 8),
          Flexible(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(spacing: 4, children: [
                  Text('${comment.user.firstName} ${comment.user.lastName}',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                          color: AppColors.textPrimary)),
                  Text(timeago.format(comment.createdAt.toDate()),
                      style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          height: 1.3)),
                ]),
                Text(comment.comment,
                    softWrap: true,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        height: 1.4,
                        color: AppColors.textSecondary))
              ]))
        ]));
  }
}
