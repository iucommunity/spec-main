import 'package:flutter/material.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/design/tokens.dart';

class ContactItem extends StatelessWidget {
  const ContactItem({
    super.key,
    required this.avatarUrl,
    required this.firstName,
    required this.lastName,
    this.trailing,
    this.onTap,
  });
  final String avatarUrl;
  final String firstName;
  final String lastName;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          AvatarWidget(avatarUrl: avatarUrl, name: firstName),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              '$firstName $lastName',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ],
        ],
      ),
    ),
    );
  }
}
