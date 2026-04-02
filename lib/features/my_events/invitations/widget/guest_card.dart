import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/core/models/guest_model.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/glass_card.dart';

class GuestCard extends StatelessWidget {
  final InvitationModel guest;
  const GuestCard({required this.guest, super.key});

  Color get _statusColor {
    switch (guest.attendingStatus) {
      case 'Attending':
        return AppColors.success;
      case 'Not Attending':
        return AppColors.error;
      case 'Pending':
      default:
        return AppColors.warning;
    }
  }

  IconData get _statusIcon {
    switch (guest.attendingStatus) {
      case 'Attending':
        return Icons.check_circle_rounded;
      case 'Not Attending':
        return Icons.cancel_rounded;
      case 'Pending':
      default:
        return Icons.schedule_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor;

    return GlassCardLite(
      borderRadius: AppRadii.md,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          // Avatar
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            child: guest.avatarUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: guest.avatarUrl,
                    width: 42,
                    height: 42,
                    memCacheHeight: 84,
                    memCacheWidth: 84,
                    fit: BoxFit.cover,
                    errorWidget: (context, url, error) => _initialsAvatar,
                  )
                : _initialsAvatar,
          ),

          const SizedBox(width: AppSpacing.md),

          // Name
          Expanded(
            child: Text(
              '${guest.firstName} ${guest.lastName}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),

          const SizedBox(width: AppSpacing.sm),

          // Status pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: AppRadii.pillBorder,
              border: Border.all(
                color: statusColor.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_statusIcon, size: 13, color: statusColor),
                const SizedBox(width: 5),
                Text(
                  guest.attendingStatus,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget get _initialsAvatar {
    final f = guest.firstName.isNotEmpty ? guest.firstName[0] : '';
    final l = guest.lastName.isNotEmpty ? guest.lastName[0] : '';
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      alignment: Alignment.center,
      child: Text(
        '$f$l'.toUpperCase(),
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
