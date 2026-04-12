import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/core/services/invitation_service.dart';
import 'package:go_router/go_router.dart';

class InvitationCard extends StatelessWidget {
  final Map<String, dynamic> event;
  final String status;
  final String invitedBy;
  const InvitationCard({required this.event, required this.status, this.invitedBy = '', super.key});

  @override
  Widget build(BuildContext context) {
    final eventStart = (event['start'] as Timestamp?)?.toDate() ?? DateTime.now();
    final venueTitle = event['venue_title'] as String? ?? '';
    final imageUrl = event['image_url'] as String? ?? '';
    final bool isEventPast = eventStart.isBefore(DateTime.now());
    final bool isCancelled = event['status'] == 'cancelled';
    final String displayStatus = isCancelled
        ? 'Cancelled'
        : status == 'Attending' && isEventPast
            ? 'Attended'
            : status;

    return GestureDetector(
      onTap: () {
        final eventId = event['id'] as String?;
        if (eventId != null) {
          context.push('/invitations/event/$eventId', extra: {
            'event': event,
            'invited_by': invitedBy,
            'status': status,
          });
        }
      },
      child: Container(
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.glassBorder),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.sm),
                child: imageUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: imageUrl,
                        width: 80,
                        height: 80,
                        memCacheHeight: 160,
                        memCacheWidth: 160,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) => Container(
                          width: 80,
                          height: 80,
                          color: AppColors.surface,
                          child: const Icon(
                            IconlyLight.image,
                            color: AppColors.textMuted,
                          ),
                        ),
                      )
                    : Container(
                        width: 80,
                        height: 80,
                        color: AppColors.surface,
                        child: const Icon(
                          IconlyLight.image,
                          color: AppColors.textMuted,
                        ),
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event['name'] as String? ?? 'Event',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          IconlyLight.calendar,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            AppHelper.formatDateTime(eventStart),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          IconlyLight.location,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            venueTitle.isEmpty ? 'Not Set' : venueTitle,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (isCancelled || status != 'Pending')
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: displayStatus == 'Cancelled'
                        ? AppColors.error.withValues(alpha: 0.15)
                        : displayStatus == 'Attended'
                            ? AppColors.textMuted.withValues(alpha: 0.15)
                            : displayStatus == 'Attending'
                                ? AppColors.success.withValues(alpha: 0.15)
                                : AppColors.error.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppRadii.xs),
                  ),
                  child: Text(
                    displayStatus,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: displayStatus == 'Cancelled'
                          ? AppColors.error
                          : displayStatus == 'Attended'
                              ? AppColors.textSecondary
                              : displayStatus == 'Attending'
                                  ? AppColors.success
                                  : AppColors.error,
                    ),
                  ),
                ),
            ],
          ),
          if (isCancelled) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppRadii.xs),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.2),
                ),
              ),
              child: const Row(
                children: [
                  Icon(IconlyLight.close_square, size: 16, color: AppColors.error),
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
          ] else if (status == 'Pending') ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ActionButton(
                    buttonText: 'Accept',
                    onPressed: () async {
                      AppHelper.setShowLoading(true);
                      try {
                        await InvitationService.updateInviationsStatus(
                          event['id'] as String,
                          true,
                        );
                      } catch (e) {
                        AppHelper.showAlert(
                          context: context,
                          content: 'Failed to accept invitation',
                        );
                      } finally {
                        AppHelper.setShowLoading(false);
                      }
                    },
                    isActive: true,
                    icon: IconlyLight.activity,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ActionButton(
                    buttonText: 'Decline',
                    onPressed: () async {
                      AppHelper.setShowLoading(true);
                      try {
                        await InvitationService.updateInviationsStatus(
                          event['id'] as String,
                          false,
                        );
                      } catch (e) {
                        AppHelper.showAlert(
                          context: context,
                          content: 'Failed to decline invitation',
                        );
                      } finally {
                        AppHelper.setShowLoading(false);
                      }
                    },
                    isActive: false,
                    icon: IconlyLight.close_square,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
    );
  }
}
