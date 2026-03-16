import 'package:go_router/go_router.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/video_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/animated_list_item.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/features/notifications/notification_detail_dialog.dart';
import 'package:spectraven/features/notifications/review_dialog.dart';
import 'package:firebase_ui_firestore/firebase_ui_firestore.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:iconly/iconly.dart';
import 'package:timeago_flutter/timeago_flutter.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({Key? key}) : super(key: key);

  @override
  _NotificationsPageState createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _anim = ListAnimationTracker();
  Query query = FirebaseFirestore.instance
      .collection('users')
      .doc(AuthService.me!.uid)
      .collection('notifications')
      .orderBy('created_at', descending: true);

  @override
  void initState() {
    super.initState();
    AppHelper.notificationCount.value = 0;
    _markAllNotificationsRead();
  }

  Future<void> _markAllNotificationsRead() async {
    final snapshot = await query.where('read', isEqualTo: false).get();
    final batch = FirebaseFirestore.instance.batch();

    for (var doc in snapshot.docs) {
      batch.update(doc.reference, {'read': true});
    }
    batch.update(
        FirebaseFirestore.instance
            .collection("realtime_data")
            .doc(AuthService.me!.uid),
        {'notification_count': 0});
    await batch.commit();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: const GlassAppBar(title: 'Notifications'),
        body: SafeArea(
          top: false,
          child: FirestoreListView.separated(
            query: query,
            padding: const EdgeInsets.all(20),
            loadingBuilder: (context) => const LoadingOverlay(),
            errorBuilder: (context, obj, trace) => const NoDataWidget(
              text: 'No Notifications',
            ),
            emptyBuilder: (context) =>
                const NoDataWidget(text: 'No Notifications'),
            itemBuilder: (context, snapshot) =>
                _anim.wrap(_buildNotificationTile(snapshot)),
            separatorBuilder: (context, index) => const SizedBox(height: 10),
          ),
        ),
    );
  }

  String? _routeForMessage(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invited to')) {
      return '/invitations?tab=0';
    }
    if (lower.contains('contact request') && lower.contains('sent')) {
      return '/contacts?tab=1';
    }
    if (lower.contains('contact request') && lower.contains('accepted')) {
      return '/contacts?tab=0';
    }
    return null;
  }

  void _onNotificationTap(Map<String, dynamic> data, DocumentReference docRef) {
    final type = data['type'] as String?;

    // Review notifications
    if (type == 'event_review' || type == 'service_review') {
      final reviewed = data['reviewed'] == true;
      if (reviewed) return;
      final notifData = data['data'] as Map<String, dynamic>? ?? {};
      AppHelper.showPopup(
        context,
        ReviewDialog(
          type: type!,
          data: notifData,
          notificationRef: docRef,
        ),
      );
      return;
    }

    // Structured notifications with detail dialogs
    if (type == 'ticket_purchase' || type == 'refund') {
      AppHelper.showPopup(
        context,
        NotificationDetailDialog(notificationData: data),
      );
      return;
    }

    // Booking request — vendor taps to see booking details
    if (type == 'booking_request') {
      final notifData = data['data'] as Map<String, dynamic>?;
      final bookingId = notifData?['booking_id'] as String?;
      if (bookingId != null) {
        context.push('/marketplace/vendor/booking/$bookingId');
        return;
      }
    }

    // Booking response — organizer taps to see booking response
    if (type == 'booking_confirmed' || type == 'booking_declined') {
      final notifData = data['data'] as Map<String, dynamic>?;
      final bookingId = notifData?['booking_id'] as String?;
      if (bookingId != null) {
        context.push('/bookings/response/$bookingId');
        return;
      }
    }

    // Booking completed — vendor taps to see booking details
    if (type == 'booking_completed' || type == 'booking_payout') {
      final notifData = data['data'] as Map<String, dynamic>?;
      final bookingId = notifData?['booking_id'] as String?;
      if (bookingId != null) {
        context.push('/marketplace/vendor/booking/$bookingId');
        return;
      }
    }

    // Video submission — organizer can accept or decline
    if (type == 'video_submission') {
      final reviewed = data['reviewed'] == true;
      if (reviewed) return;
      final notifData = data['data'] as Map<String, dynamic>? ?? {};
      _showVideoSubmissionDialog(notifData, docRef);
      return;
    }

    // Cancelled event — navigate to accepted invitations
    if (type == 'event_cancelled') {
      context.push('/invitations?tab=1');
      return;
    }

    // Event ended — navigate to event
    if (type == 'event_ended') {
      final eventData = data['data'] as Map<String, dynamic>?;
      final eventId = eventData?['event_id'] as String?;
      if (eventId != null) {
        context.push('/explore_events/$eventId');
        return;
      }
    }

    // Legacy message-based routing
    final message = data['message'] as String? ?? '';
    final route = _routeForMessage(message);
    if (route != null) {
      context.push(route);
    }
  }

  Widget _buildNotificationTile(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final bool isUnread = data['read'] == false;
    final String message = data['message'] ?? '';
    final String type = data['type'] as String? ?? '';
    final iconData = _iconForType(type) ?? _iconForMessage(message);

    return Dismissible(
      key: ValueKey(doc.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        child: const Icon(Icons.delete_outline_rounded,
            color: AppColors.error, size: 24),
      ),
      onDismissed: (_) => doc.reference.delete(),
      child: GestureDetector(
        onTap: () => _onNotificationTap(data, doc.reference),
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isUnread ? AppColors.glassFillLight : AppColors.glassFill,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(
              color: isUnread ? AppColors.glassBorderBlue : AppColors.glassBorder,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Icon with unread badge ──
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                    ),
                    child: Icon(
                      iconData,
                      size: 22,
                      color: AppColors.primary,
                    ),
                  ),
                  if (isUnread)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.background,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),

              // ── Message + time ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isUnread ? FontWeight.w500 : FontWeight.w400,
                        color: AppColors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Timeago(
                          builder: (context, value) => Text(
                            value,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                          date: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
                        ),
                        if (data['reviewed'] == true) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.15),
                              borderRadius:
                                  BorderRadius.circular(AppRadii.pill),
                            ),
                            child: const Text(
                              'Reviewed',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconForMessage(String message) {
    final lower = message.toLowerCase();

    if (lower.contains('ticket') && lower.contains('purchased')) {
      return IconlyLight.ticket;
    }
    if (lower.contains('invited to')) {
      return IconlyLight.send;
    }
    if (lower.contains('canceled')) {
      return IconlyLight.close_square;
    }
    if (lower.contains('contact request') && lower.contains('sent')) {
      return IconlyLight.add_user;
    }
    if (lower.contains('contact request') && lower.contains('accepted')) {
      return IconlyLight.user;
    }
    if (lower.contains('has been ended')) {
      return IconlyLight.tick_square;
    }
    if (lower.contains('refund')) {
      return IconlyLight.wallet;
    }
    return IconlyLight.notification;
  }

  IconData? _iconForType(String type) {
    return switch (type) {
      'booking_request' => Icons.shopping_cart_outlined,
      'booking_confirmed' => IconlyLight.tick_square,
      'booking_declined' => IconlyLight.close_square,
      'booking_completed' => Icons.check_circle_rounded,
      'booking_payout' => Icons.account_balance_wallet_rounded,
      'event_review' => Icons.star_outline_rounded,
      'service_review' => Icons.rate_review_outlined,
      'video_submission' => Icons.videocam_rounded,
      _ => null,
    };
  }

  void _showVideoSubmissionDialog(
      Map<String, dynamic> data, DocumentReference docRef) {
    final videoId = data['video_id'] as String?;
    final submitterName =
        '${data['submitter_first_name'] ?? ''} ${data['submitter_last_name'] ?? ''}'
            .trim();
    final eventName = data['event_name'] as String? ?? 'your event';

    AppHelper.showPopup(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.videocam_rounded, size: 40, color: AppColors.primary),
          const SizedBox(height: 16),
          const Text(
            'Video Submission',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$submitterName submitted a video for "$eventName"',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            spacing: 12,
            children: [
              // Decline
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    Navigator.of(context).pop('decline');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.3)),
                    ),
                    child: const Text(
                      'Decline',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ),
              ),
              // Accept
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    Navigator.of(context).pop('accept');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      gradient: AppGradients.primary,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: const Text(
                      'Accept',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      onPop: (result) async {
        if (result == null || videoId == null) return;
        AppHelper.setShowLoading(true);
        try {
          if (result == 'accept') {
            await VideoService.approveVideo(videoId);
          } else if (result == 'decline') {
            await VideoService.rejectVideo(videoId);
          }
          await docRef.update({'reviewed': true});
        } catch (e) {
          if (mounted) {
            AppHelper.showAlert(
              context: context,
              content: 'Failed to ${result == 'accept' ? 'approve' : 'decline'} video',
            );
          }
        } finally {
          AppHelper.setShowLoading(false);
        }
      },
    );
  }
}
