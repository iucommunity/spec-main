import 'package:flutter/cupertino.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_item_page.dart';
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

  Widget _buildNewEventNotificationCard(
      String eventId, String message, bool isUnread) {
    return FutureBuilder<DocumentSnapshot>(
      future:
          FirebaseFirestore.instance.collection('events').doc(eventId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final eventData = snapshot.data!.data() as Map<String, dynamic>;
        final imageUrl =
            (eventData['image_urls'] as List<dynamic>?)?.first as String? ?? '';
        final eventName = eventData['name'] as String? ?? 'Event';
        final start = eventData['start'] as Timestamp?;
        final venueTitle = eventData['venue_title'] as String? ?? 'Venue TBA';
        final organizerId = eventData['user_id'] as String?;
        final isOnline = eventData['is_online'] as bool? ?? false;
        final payType = eventData['pay_type'] as String? ?? 'Free';
        final tickets = (eventData['tickets'] as List<dynamic>?) ?? [];

        final dateStr = start != null
            ? formatDateTimeRange(
                start.toDate(),
                (eventData['end'] as Timestamp?)?.toDate() ?? start.toDate(),
              )
            : '';

        return Container(
          decoration: BoxDecoration(
            color: isUnread ? AppColors.glassFillLight : AppColors.glassFill,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(
              color: isUnread ? AppColors.glassBorderBlue : AppColors.glassBorder,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Event card at top
              if (imageUrl.isNotEmpty)
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(AppRadii.md),
                    topRight: Radius.circular(AppRadii.md),
                  ),
                  child: CachedNetworkImage(
                    imageUrl: imageUrl,
                    width: double.infinity,
                    height: 140,
                    fit: BoxFit.cover,
                    placeholder: (_, __) =>
                        Container(color: AppColors.surface),
                    errorWidget: (_, __, ___) => Container(
                      color: AppColors.surface,
                      child: const Icon(Icons.image_not_supported_outlined,
                          color: AppColors.textMuted, size: 40),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Event title with event type and price badges
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            eventName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Event type badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Text(
                            isOnline ? 'Online' : 'Offline',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Price badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Text(
                            _getPriceLabel(payType, tickets),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (dateStr.isNotEmpty) ...[
                      Row(
                        children: [
                          const Icon(IconlyLight.calendar,
                              size: 13, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              dateStr,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                    ],
                    Row(
                      children: [
                        Icon(
                          isOnline ? Icons.videocam_outlined : IconlyLight.location,
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            isOnline ? 'Online Event' : venueTitle,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Organizer avatar & notification text with border
              Container(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: AppColors.glassBorder,
                      width: 1,
                    ),
                  ),
                ),
                padding: const EdgeInsets.all(12),
                child: organizerId != null
                    ? FutureBuilder<DocumentSnapshot>(
                        future: FirebaseFirestore.instance
                            .collection('users')
                            .doc(organizerId)
                            .get(),
                        builder: (context, userSnapshot) {
                          if (!userSnapshot.hasData ||
                              !userSnapshot.data!.exists) {
                            return _buildDefaultNotificationRow(message, isUnread);
                          }

                          final userData =
                              userSnapshot.data!.data() as Map<String, dynamic>;
                          final avatarUrl =
                              userData['avatar_url'] as String? ?? '';
                          final firstName =
                              userData['first_name'] as String? ?? 'User';

                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AvatarWidget(
                                avatarUrl: avatarUrl,
                                name: firstName,
                                radius: 18,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildStyledMessage(message, isUnread),
                                    const SizedBox(height: 4),
                                    Text(
                                      'just now',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      )
                    : _buildDefaultNotificationRow(message, isUnread),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDefaultNotificationRow(String message, bool isUnread) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.secondary,
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
          child: Icon(
            Icons.event_outlined,
            size: 18,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStyledMessage(message, isUnread),
              const SizedBox(height: 4),
              Text(
                'just now',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _getPriceLabel(String payType, List<dynamic> tickets) {
    if (payType == 'Free' || tickets.isEmpty) {
      return 'Free';
    }
    final price = (tickets.first as Map<String, dynamic>)['price'] ?? 0;
    if (payType == 'USDC') {
      return '${price.toStringAsFixed(0)} USDC';
    }
    return '\$${(price as num).toStringAsFixed(2)}';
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

    // Booking request — vendor taps to see pending booking requests
    if (type == 'booking_request') {
      context.push('/marketplace/vendor/booking-requests?tab=0');
      return;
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

    // Video submission — show the video, mark as reviewed
    if (type == 'video_submission') {
      final reviewed = data['reviewed'] == true;
      if (reviewed) return;
      final notifData = data['data'] as Map<String, dynamic>? ?? {};
      _showSubmittedVideo(notifData, docRef);
      return;
    }

    // Cancelled event — no navigation needed
    if (type == 'event_cancelled') {
      return;
    }

    // Event fund — navigate to transaction history
    if (type == 'event_fund') {
      context.push('/transactions');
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

    // New public event in your area — navigate to event details
    if (type == 'new_public_event') {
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
    final notifData = data['data'] as Map<String, dynamic>? ?? {};
    final eventId = notifData['event_id'] as String?;

    // For new_public_event notifications, show event card
    if (type == 'new_public_event' && eventId != null) {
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
          child: _buildNewEventNotificationCard(eventId, message, isUnread),
        ),
      );
    }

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
              // ── Icon/Avatar with unread badge ──
              _buildNotificationIconOrAvatar(type, notifData, isUnread),
              const SizedBox(width: 12),

              // ── Message + time ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStyledMessage(message, isUnread),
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

  Widget _buildStyledMessage(String message, bool isUnread) {
    final regex = RegExp(r"'([^']+)'");
    final matches = regex.allMatches(message);

    if (matches.isEmpty) {
      return Text(
        message,
        style: TextStyle(
          fontSize: 14,
          fontWeight: isUnread ? FontWeight.w500 : FontWeight.w400,
          color: AppColors.textPrimary,
          height: 1.4,
        ),
      );
    }

    final spans = <InlineSpan>[];
    int lastEnd = 0;

    for (final match in matches) {
      // Text before the match
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: message.substring(lastEnd, match.start)));
      }
      // The matched name in blue bold
      spans.add(TextSpan(
        text: match.group(1)!,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ));
      lastEnd = match.end;
    }

    // Remaining text after last match
    if (lastEnd < message.length) {
      spans.add(TextSpan(text: message.substring(lastEnd)));
    }

    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontSize: 14,
          fontWeight: isUnread ? FontWeight.w500 : FontWeight.w400,
          color: AppColors.textPrimary,
          height: 1.6,
        ),
        children: spans,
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

  Widget _buildNotificationIconOrAvatar(
      String type, Map<String, dynamic> notifData, bool isUnread) {
    // Check if this notification type should display an avatar
    if (_shouldDisplayAvatar(type)) {
      return Stack(
        clipBehavior: Clip.none,
        children: [
          _buildAvatarContent(type, notifData),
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
      );
    }

    // For logo and icon content, wrap in container
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.secondary,
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
          child: _buildIconOrAvatarContent(type, notifData),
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
    );
  }

  bool _shouldDisplayAvatar(String type) {
    return type == 'ticket_purchase' ||
        type == 'refund' ||
        type == 'contact_accepted' ||
        type == 'invitation_created' ||
        type == 'event_review' ||
        type == 'booking_completed' ||
        type == 'booking_request' ||
        type == 'booking_confirmed' ||
        type == 'booking_declined' ||
        type == 'service_review' ||
        type == 'video_submission' ||
        type == 'video_approved' ||
        type == 'video_declined';
  }

  Widget _buildAvatarContent(String type, Map<String, dynamic> notifData) {
    String? userIdToFetch;

    if (type == 'ticket_purchase' || type == 'refund') {
      userIdToFetch = notifData['buyer_id'] as String?;
    } else if (type == 'contact_accepted') {
      userIdToFetch = notifData['accepter_id'] as String?;
    } else if (type == 'invitation_created') {
      userIdToFetch = notifData['invited_by'] as String?;
    } else if (type == 'event_review' ||
        type == 'video_approved' ||
        type == 'video_declined') {
      userIdToFetch = notifData['organizer_id'] as String?;
    } else if (type == 'booking_request' || type == 'booking_completed') {
      userIdToFetch = notifData['organizer_id'] as String?;
    } else if (type == 'booking_confirmed' || type == 'booking_declined') {
      userIdToFetch = notifData['vendor_id'] as String?;
    } else if (type == 'service_review') {
      userIdToFetch = notifData['vendor_id'] as String?;
    } else if (type == 'video_submission') {
      userIdToFetch = notifData['submitter_id'] as String?;
    }

    if (userIdToFetch != null) {
      return FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('users')
            .doc(userIdToFetch)
            .get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return AvatarWidget(
              avatarUrl: '',
              name: '?',
              radius: 22,
            );
          }
          final userData = snapshot.data!.data() as Map<String, dynamic>;
          final avatarUrl = userData['avatar_url'] as String? ?? '';
          final firstName = userData['first_name'] as String? ?? 'U';

          return AvatarWidget(
            avatarUrl: avatarUrl,
            name: firstName,
            radius: 22,
          );
        },
      );
    }

    return AvatarWidget(
      avatarUrl: '',
      name: '?',
      radius: 22,
    );
  }

  Widget _buildIconOrAvatarContent(String type, Map<String, dynamic> notifData) {
    // Use app logo for payment and cancellation notifications
    if (type == 'booking_payout' || type == 'event_cancelled') {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: SvgPicture.asset(
          'assets/images/spectra.svg',
          fit: BoxFit.contain,
        ),
      );
    }

    final message = notifData['message'] as String? ?? '';

    // Use app logo for refund-related messages
    if (message.toLowerCase().contains('refund') &&
        message.toLowerCase().contains('successfully')) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: SvgPicture.asset(
          'assets/images/spectra.svg',
          fit: BoxFit.contain,
        ),
      );
    }

    // Default icon-based notifications
    return Center(
      child: Icon(
        _iconForType(type) ?? _iconForMessage(message),
        size: 22,
        color: AppColors.primary,
      ),
    );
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
      'video_approved' => Icons.check_circle_rounded,
      'video_declined' => Icons.cancel_rounded,
      'new_public_event' => Icons.event_outlined,
      _ => null,
    };
  }

  Future<void> _showSubmittedVideo(
      Map<String, dynamic> data, DocumentReference docRef) async {
    final videoId = data['video_id'] as String?;
    if (videoId == null) return;

    try {
      final videoDoc = await FirebaseFirestore.instance
          .collection('videos')
          .doc(videoId)
          .get();
      if (!videoDoc.exists) {
        if (mounted) {
          AppHelper.showAlert(
              context: context, content: 'Video no longer exists');
        }
        await docRef.update({'reviewed': true});
        return;
      }

      final video = VideoModel.fromJson(
          videoDoc.data() as Map<String, dynamic>, videoDoc.id);

      if (video.playbackId == null || video.playbackId!.isEmpty) {
        if (mounted) {
          AppHelper.showAlert(
              context: context,
              content: 'Video is still processing. Please check back later.');
        }
        return;
      }

      if (mounted) {
        await showCupertinoModalPopup(
          context: context,
          useRootNavigator: true,
          builder: (_) => VideoItemPage(
                video: video,
                play: true,
                displayMode: VideoDisplayMode.avatarOnly,
              ),
        );
      }

      await docRef.update({'reviewed': true});
    } catch (e) {
      if (mounted) {
        AppHelper.showAlert(
            context: context, content: 'Failed to load video');
      }
    }
  }
}
