import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/invitation_service.dart';

class InvitationCard extends StatelessWidget {
  final Map<String, dynamic> event;
  final String status;
  const InvitationCard({required this.event, required this.status, super.key});

  @override
  Widget build(BuildContext context) {
    final eventStart = (event['start'] as Timestamp).toDate();
    final venueTitle = event['venue_title'] as String? ?? '';

    return Card.outlined(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: event['image_url'] as String? ?? '',
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                    errorWidget: (context, url, error) => Container(
                      width: 80,
                      height: 80,
                      color: ColorConstants.border,
                      child: const Icon(
                        IconlyLight.image,
                        color: ColorConstants.hint,
                      ),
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
                        style: TextStyles.h5.copyWith(
                          color: ColorConstants.typo,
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
                            color: ColorConstants.hint,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              AppHelper.formatDateTime(eventStart),
                              style: TextStyles.textSmall.copyWith(
                                color: ColorConstants.hint,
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
                            color: ColorConstants.hint,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              venueTitle.isEmpty ? 'Not Set' : venueTitle,
                              style: TextStyles.textSmall.copyWith(
                                color: ColorConstants.hint,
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
                if (status != 'Pending')
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: status == 'Attending'
                          ? ColorConstants.green.withOpacity(0.1)
                          : ColorConstants.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      status,
                      style: TextStyles.labelSmall.copyWith(
                        color: status == 'Attending'
                            ? ColorConstants.green
                            : ColorConstants.red,
                      ),
                    ),
                  ),
              ],
            ),
            if (status == 'Pending') ...[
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
