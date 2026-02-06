import 'package:flutter/material.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/design/tokens.dart';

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
    final hasUnread = showBadge && unreadCount != null && unreadCount! > 0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          AvatarWidget(avatarUrl: avatarUrl, name: senderName, radius: 26),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  senderName,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight:
                        hasUnread ? FontWeight.w600 : FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (messagePreview != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    messagePreview!,
                    style: TextStyle(
                      fontSize: 13,
                      color: hasUnread
                          ? AppColors.textSecondary
                          : AppColors.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (hasUnread) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Text(
                '$unreadCount',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
