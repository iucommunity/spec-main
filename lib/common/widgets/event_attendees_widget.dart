import 'package:flutter/material.dart';
import 'package:spectraven/common/widgets/attendees_bottom_sheet.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/design/tokens.dart';

class EventAttendeesWidget extends StatelessWidget {
  final String eventId;
  final int attendeeCount;
  final List<RecentAttendee> recentAttendees;
  final bool showViewAll;
  final double avatarRadius;
  final bool isOnline;
  final String? payType;

  const EventAttendeesWidget({
    super.key,
    required this.eventId,
    required this.attendeeCount,
    required this.recentAttendees,
    this.showViewAll = false,
    this.avatarRadius = 14,
    this.isOnline = false,
    this.payType,
  });

  @override
  Widget build(BuildContext context) {
    if (attendeeCount == 0) {
      // Only show "No attendees yet" if NOT offline free event
      final isOfflineFree = !isOnline && payType == 'Free';
      if (isOfflineFree) return const SizedBox.shrink();

      return const Text(
        'No attendees yet',
        style: TextStyle(
          fontSize: 13,
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      );
    }

    return Row(
      children: [
        // Overlapping avatars
        if (recentAttendees.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: SizedBox(
              width: _avatarRowWidth + 3,
              height: avatarRadius * 2 + 3,
              child: Stack(
                clipBehavior: Clip.none,
                children: List.generate(recentAttendees.length, (index) {
                  final offset = index * avatarRadius * 1.3;
                  return Positioned(
                    left: offset,
                    top: 0,
                    child: AvatarWidget(
                      avatarUrl: recentAttendees[index].avatarUrl,
                      name: recentAttendees[index].firstName,
                      radius: avatarRadius,
                    ),
                  );
                }),
              ),
            ),
          ),
        if (recentAttendees.isNotEmpty) const SizedBox(width: 8),
        // Count text
        Expanded(
          child: Text(
            '$attendeeCount attending',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        // View All button
        if (showViewAll)
          GestureDetector(
            onTap: () => _showAttendeesSheet(context),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'View All',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(width: 4),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
      ],
    );
  }

  double get _avatarRowWidth {
    if (recentAttendees.isEmpty) return 0;
    final count = recentAttendees.length;
    return (count - 1) * avatarRadius * 1.3 + avatarRadius * 2;
  }

  void _showAttendeesSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      builder: (_) => AttendeesBottomSheet(eventId: eventId),
    );
  }
}
