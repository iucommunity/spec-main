import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/core/models/user_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';

class PrivateEventDetailPage extends StatelessWidget {
  final Map<String, dynamic> eventData;
  final String invitedBy;
  final String status;
  const PrivateEventDetailPage({
    required this.eventData,
    required this.invitedBy,
    this.status = 'Pending',
    super.key,
  });

  Future<String> _fetchCurrentStatus() async {
    try {
      final eventId = eventData['id'] as String? ?? '';
      final uid = AuthService.me?.uid;

      if (eventId.isEmpty || uid == null) return status;

      final invDoc = await FirebaseFirestore.instance
          .collection('events')
          .doc(eventId)
          .collection('invitations')
          .doc(uid)
          .get();

      if (invDoc.exists) {
        final invData = invDoc.data() as Map<String, dynamic>?;
        final contactId = invData?['contact_id'] as String?;
        final attendingStatus = invData?['attending_status'] as String?;
        final invitedBy = invData?['invited_by'] as String?;

        final uidEqualsContactId = uid == contactId;

        debugPrint('===== Fetched Invitation =====');
        debugPrint('Current User UID: $uid');
        debugPrint('Invitation contact_id: $contactId');
        debugPrint('UID == contact_id: $uidEqualsContactId');
        debugPrint('attending_status: $attendingStatus');
        debugPrint('invited_by (Organizer): $invitedBy');
        debugPrint('===============================');
        return attendingStatus ?? status;
      }
      debugPrint('===== Fetched Invitation =====');
      debugPrint('Current User UID: $uid');
      debugPrint('Invitation Document NOT FOUND');
      debugPrint('===============================');
      return status;
    } catch (e) {
      debugPrint('Error fetching invitation status: $e');
      return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialEventId = eventData['id'] as String? ?? '';

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('events')
          .doc(initialEventId)
          .snapshots(),
      builder: (context, eventSnapshot) {
        final currentEventData = eventSnapshot.data?.data() as Map<String, dynamic>? ?? eventData;

        // Use document ID from snapshot, fallback to initial eventId
        final eventId = eventSnapshot.data?.id ?? initialEventId;

        final name = currentEventData['name'] as String? ?? '';
        final description = currentEventData['description'] as String? ?? '';
        final venueTitle = currentEventData['venue_title'] as String? ?? '';
        final imageUrl = currentEventData['image_url'] as String? ?? '';
        final eventStatus = currentEventData['status'] as String? ?? '';
        final isCancelled = eventStatus == 'cancelled';
        final start = (currentEventData['start'] as Timestamp?)?.toDate() ?? DateTime.now();
        final end = (currentEventData['end'] as Timestamp?)?.toDate() ?? DateTime.now();
        final isOnline = currentEventData['is_online'] as bool? ?? false;
        final eventEnded = end.isBefore(DateTime.now());

        return _buildEventDetails(name, description, venueTitle, imageUrl, eventStatus,
            isCancelled, start, end, isOnline, eventId, eventEnded);
      },
    );
  }

  Widget _buildEventDetails(String name, String description, String venueTitle,
      String imageUrl, String eventStatus, bool isCancelled, DateTime start,
      DateTime end, bool isOnline, String eventId, bool eventEnded) {

    return AppScaffold(
        appBar: const GlassAppBar(title: "Event Details"),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              spacing: 24,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Event image
                if (imageUrl.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      width: double.infinity,
                      height: 250,
                      memCacheHeight: 500,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) =>
                          const SizedBox.shrink(),
                    ),
                  ),
                // Title
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                // Cancelled banner
                if (isCancelled)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppRadii.xs),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.2),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(IconlyLight.close_square,
                            size: 16, color: AppColors.error),
                        SizedBox(width: 8),
                        Text(
                          'This event has been cancelled',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                // Total invitations (hidden if cancelled)
                if (!isCancelled && eventId.isNotEmpty)
                  _buildInvitationCount(eventId),
                // Date/time and venue
                Column(
                  spacing: 8,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          IconlyLight.calendar,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            formatDateTimeRange(start, end),
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          IconlyLight.location,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            venueTitle.isEmpty
                                ? "Venue Not Set"
                                : venueTitle,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                // Organizer info
                if (invitedBy.isNotEmpty)
                  FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance
                        .collection('users')
                        .doc(invitedBy)
                        .get(),
                    builder: (context, userSnapshot) {
                      if (!userSnapshot.hasData ||
                          !userSnapshot.data!.exists) {
                        return const SizedBox.shrink();
                      }
                      final userData = userSnapshot.data!.data()
                          as Map<String, dynamic>;
                      final user = UserModel.fromJson(
                        userData,
                        userSnapshot.data!.id,
                      );
                      return GestureDetector(
                        onTap: () {
                          context.push('/browse_profile/$invitedBy');
                        },
                        behavior: HitTestBehavior.translucent,
                        child: Row(
                          spacing: 16,
                          children: [
                            AvatarWidget(
                                avatarUrl: user.avatarUrl,
                                name: user.firstName,
                                radius: 24),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                spacing: 4,
                                children: [
                                  Text(
                                    '${user.firstName} ${user.lastName}',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const Text(
                                    'Organizer',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                // Description
                if (description.isNotEmpty)
                  Column(
                    spacing: 8,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "About Event",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                // Join Event button for online events when accepted
                if (isOnline && !eventEnded && !isCancelled)
                  FutureBuilder<String>(
                    future: _fetchCurrentStatus(),
                    builder: (context, snapshot) {
                      final currentStatus = snapshot.data ?? status;
                      final hasAccepted = currentStatus == 'Attending';
                      final eventHasStarted = eventStatus == 'live';

                      if (hasAccepted) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 24),
                          child: MyButton(
                            onPressed: () {
                              // Debug: Check user UID and invitation contact_id
                              debugPrint('===== DEBUG: Join Event Button Pressed =====');
                              debugPrint('Current User UID: ${AuthService.me?.uid}');
                              debugPrint('Invitation invited_by (Organizer): $invitedBy');
                              debugPrint('Event ID: $eventId');
                              debugPrint('Event Status: $eventStatus');
                              debugPrint('Event Has Started: $eventHasStarted');
                              debugPrint('User Current Status: $currentStatus');
                              debugPrint('=========================================');

                              if (eventHasStarted) {
                                // Event is live - join directly
                                context.push('/online_event_live/$eventId');
                              } else {
                                // Event hasn't started - show alert
                                showDialog(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    backgroundColor: AppColors.surface,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    title: const Text('Event Not Started'),
                                    content: Text(
                                      'This event will start on ${formatDateTimeRange(start, end)}. '
                                      'You can join once the event starts.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text(
                                          'OK',
                                          style: TextStyle(
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }
                            },
                            buttonText: 'Join Event',
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
              ],
            ),
          ),
        ),
    );
  }

  Widget _buildInvitationCount(String eventId) {
    return FutureBuilder<AggregateQuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('events')
          .doc(eventId)
          .collection('invitations')
          .count()
          .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        final count = snapshot.data!.count ?? 0;
        return Row(
          children: [
            const Icon(
              IconlyLight.user_1,
              size: 20,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              '$count invited',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        );
      },
    );
  }
}
