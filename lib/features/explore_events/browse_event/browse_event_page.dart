import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/common/widgets/event_attendees_widget.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/slide_widget.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/models/user_model.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';
import 'package:spectraven/design/widgets/glass_card.dart';
import 'package:spectraven/features/explore_events/browse_event/widgets/purchase_dialog.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/features/explore_events/browse_event/widgets/event_video_feed.dart';

class BrowseEventPage extends StatefulWidget {
  final String eventId;
  const BrowseEventPage({required this.eventId, super.key});

  @override
  State<BrowseEventPage> createState() => _BrowseEventPageState();
}

class _BrowseEventPageState extends State<BrowseEventPage> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: const GlassAppBar(title: "Event Details"),
        body: SafeArea(
          top: false,
          child: StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('events')
                .doc(widget.eventId)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingOverlay();
              }

              if (!snapshot.hasData ||
                  !snapshot.data!.exists ||
                  snapshot.hasError) {
                return const NoDataWidget(text: 'Event not found');
              }

              final eventData = snapshot.data!.data() as Map<String, dynamic>;
              final event = EventModel.fromMap(eventData, widget.eventId);
              final isOnline = event.isOnline;
              final isOrganizer = event.userId == AuthService.me!.uid;
              final isAttendee = event.recentAttendees.any(
                (a) => a.id == AuthService.me!.uid,
              );
              return Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        spacing: 24,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Image slide with free badge
                          if (event.imageUrls.isNotEmpty)
                            Stack(
                              children: [
                                SlideWidget(imageUrls: event.imageUrls),
                                if (event.payType == 'Free')
                                  Positioned(
                                    bottom: 12,
                                    right: 12,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: AppColors.glassFill,
                                        borderRadius: AppRadii.pillBorder,
                                        border: Border.all(
                                            color: AppColors.glassBorderSubtle),
                                      ),
                                      child: ShaderMask(
                                        shaderCallback: (bounds) =>
                                            LinearGradient(
                                          colors: [
                                            const Color(0xFF4A7DFF),
                                            const Color(0xFF9D5DFF),
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ).createShader(bounds),
                                        child: const Text(
                                          'FREE',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),

                          // ── Box 1: Title + Date/Time + Venue + Organizer ──
                          GlassCardLite(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 14,
                              children: [
                                // Title
                                Text(
                                  event.name,
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                // Date/time row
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
                                        formatDateTimeRange(
                                            event.start, event.end),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                // Venue row (offline only) or Online indicator
                                if (!isOnline)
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
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            // Venue title + View Venue button
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    event.venueTitle ??
                                                        "Venue Not Set",
                                                    style: const TextStyle(
                                                      fontSize: 14,
                                                      color:
                                                          AppColors.textSecondary,
                                                    ),
                                                  ),
                                                ),
                                                if (event.venueId != null &&
                                                    event.isCustomVenue != true)
                                                  GestureDetector(
                                                    onTap: () => context.push(
                                                        '/marketplace/venues/${event.venueId}'),
                                                    child: const Text(
                                                      'View Venue',
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color: AppColors.primary,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            // Full address
                                            if (event.fullAddress != null)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                    top: 2),
                                                child: Text(
                                                  event.fullAddress!,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    color: AppColors.textMuted,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  )
                                else
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.videocam_outlined,
                                        size: 20,
                                        color: AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'Online Event',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                // Organizer info
                                FutureBuilder<DocumentSnapshot>(
                                  future: FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(event.userId)
                                      .get(),
                                  builder: (context, userSnapshot) {
                                    if (!userSnapshot.hasData) {
                                      return const SizedBox.shrink();
                                    }
                                    final userData = userSnapshot.data!.data()
                                        as Map<String, dynamic>;
                                    final user = UserModel.fromJson(
                                      userData,
                                      userSnapshot.data!.id,
                                    );
                                    return GestureDetector(
                                      onTap: () => context.push(
                                          '/browse_profile/${event.userId}'),
                                      behavior: HitTestBehavior.translucent,
                                      child: Row(
                                        spacing: 12,
                                        children: [
                                          AvatarWidget(
                                              avatarUrl: user.avatarUrl,
                                              name: user.firstName,
                                              radius: 20),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '${user.firstName} ${user.lastName}',
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w600,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                const Text(
                                                  'Organizer',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color:
                                                        AppColors.textSecondary,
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
                              ],
                            ),
                          ),

                          // ── Box 2: About Event + Attendees ──
                          GlassCardLite(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 14,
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
                                  event.description,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const Divider(color: AppColors.glassBorder),
                                EventAttendeesWidget(
                                  eventId: widget.eventId,
                                  attendeeCount: event.attendeeCount,
                                  recentAttendees: event.recentAttendees,
                                  showViewAll: true,
                                  avatarRadius: 16,
                                  isOnline: event.isOnline,
                                  payType: event.payType,
                                ),
                              ],
                            ),
                          ),

                          // ── Event Videos ──
                          EventVideoFeed(
                            eventId: event.id,
                            organizerId: event.userId,
                            isAttendee: isAttendee,
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Bottom action: Purchase Tickets (offline) or Start Event / Attend Event (online)
                  if (event.status == 'editable' || event.status == 'live')
                    if (isOnline)
                      _buildOnlineEventAction(event, isOrganizer, isAttendee)
                    else if (event.payType != 'Free' && event.status == 'editable')
                      _buildOfflineEventAction(event),
                ],
              );
            },
          ),
        ),
    );
  }

  Widget _buildOfflineEventAction(EventModel event) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: MyButton(
              buttonText: "Purchase Tickets",
              onPressed: () {
                _showTicketModal(event);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOnlineEventAction(
      EventModel event, bool isOrganizer, bool isAttendee) {
    // Start Event button is only available on My Event Detail Page, not here
    if (isOrganizer) {
      return const SizedBox.shrink();
    }

    // For non-organizers, show Attend Event or Purchase button based on access
    return FutureBuilder<Map<String, dynamic>>(
      key: ValueKey('${event.id}_action'),
      future: _canAttendOnline(event),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        final canAttendData = snapshot.data ?? {'canAttend': false, 'eventStarted': false};
        final canAttend = canAttendData['canAttend'] as bool? ?? false;
        final eventStarted = canAttendData['eventStarted'] as bool? ?? false;
        final hasAccess = canAttendData['hasPaidTicket'] as bool? ?? false;  // For private: invitation accepted, for paid: has ticket, for free: under limit

        // ✅ PAID PUBLIC EVENTS: User has ticket and event started
        if (canAttend && eventStarted) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: MyButton(
                    // JOIN EVENT #1: Paid Public (has ticket + event started)
                    buttonText: "Join Event #1",
                    onPressed: () => _onAttendOnline(event),
                  ),
                ),
              ],
            ),
          );
        }

        // ✅ PAID PUBLIC EVENTS: User has ticket but event hasn't started
        if (hasAccess && !eventStarted && event.visibility == 'public') {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: MyButton(
                    buttonText: "Join Event #2",
                    onPressed: () => _showEventNotStartedAlert(event),
                  ),
                ),
              ],
            ),
          );
        }

        // ✅ FREE PUBLIC EVENTS: Show Join button if attending
        if (event.visibility == 'public' && event.payType == 'Free' && hasAccess) {
          if (eventStarted) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: MyButton(
                      buttonText: "Join Event #3",
                      onPressed: () => _onAttendOnline(event),
                    ),
                  ),
                ],
              ),
            );
          }
        }

        // For paid public events, check if user already purchased (in recent_attendees)
        if (event.visibility == 'public' && event.payType != 'Free') {
          final uid = AuthService.me?.uid ?? '';
          final isInRecentAttendees = event.recentAttendees.any((a) => a.id == uid);

          if (event.isOnline && isInRecentAttendees) {
            // User purchased - show Join Event button
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: MyButton(
                      buttonText: "Join Event #4",
                      onPressed: () {
                        if (event.status == 'live') {
                          _onAttendOnline(event);
                        } else {
                          _showEventNotStartedAlert(event);
                        }
                      },
                    ),
                  ),
                ],
              ),
            );
          } else {
            // User hasn't purchased - show Purchase Ticket button
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: MyButton(
                      buttonText: "Purchase Ticket",
                      onPressed: () {
                        _showTicketModal(event);
                      },
                    ),
                  ),
                ],
              ),
            );
          }
        }

        return const SizedBox.shrink();
      },
    );
  }

  void _showEventNotStartedAlert(EventModel event) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Event Not Started'),
        content: Text(
          'This event will start on ${formatDateTimeRange(event.start, event.end)}. '
          'You can join once the event starts.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  Future<Map<String, dynamic>> _canAttendOnline(EventModel event) async {
    final uid = AuthService.me!.uid;
    // For online events, check actual streaming status, not just scheduled time
    final eventStarted = event.status == 'live';

    // Note: Private events are accessed through the invitations page only,
    // not through the discover/browse event page

    // Public free: check if under 100 attendees
    if (event.payType == 'Free') {
      final canAttendNow = event.attendeeCount < 100 && eventStarted;
      final hasFreeTicket = event.attendeeCount < 100;
      return {
        'canAttend': canAttendNow,
        'eventStarted': eventStarted,
        'hasAccess': hasFreeTicket,
      };
    }

    // Public paid: check if has a ticket (only for online events)
    // Uses same pattern as discover_event_item ticket badge
    if (event.payType != 'Free' && event.isOnline) {
      try {
        final snap = await FirebaseFirestore.instance
            .collectionGroup('tickets')
            .where('event.id', isEqualTo: event.id)
            .where('user_id', isEqualTo: uid)
            .limit(1)
            .get();
        final hasTicket = snap.docs.isNotEmpty;
        return {
          'canAttend': hasTicket && eventStarted,
          'eventStarted': eventStarted,
          'hasAccess': hasTicket,
        };
      } catch (e) {
        debugPrint('Error checking ticket: $e');
        return {
          'canAttend': false,
          'eventStarted': eventStarted,
          'hasAccess': false,
        };
      }
    }

    return {
      'canAttend': false,
      'eventStarted': eventStarted,
      'hasAccess': false,
    };
  }

  Future<void> _onAttendOnline(EventModel event) async {
    if (event.payType != 'Free') {
      // Paid events require QR verification
      _showQRVerificationDialog(event);
    } else {
      // Free events - join directly
      _joinEventDirectly(event);
    }
  }

  Future<void> _joinEventDirectly(EventModel event) async {
    final uid = AuthService.me!.uid;

    AppHelper.setShowLoading(true);

    try {
      // Call joinOnlineEvent Cloud Function with server-side validation
      await FirebaseFunctions.instance
          .httpsCallable('joinOnlineEvent')
          .call({
        'eventId': event.id,
      });

      // Notify organizer that attendee joined
      try {
        await FirebaseFunctions.instance
            .httpsCallable('notifyAttendeeJoined')
            .call({
          'eventId': event.id,
          'attendeeId': uid,
          'attendeeName': AuthService.meDetail?.firstName ?? 'Guest',
        });
      } catch (e) {
        debugPrint('⚠️ Failed to send attendee joined notification: $e');
      }

      AppHelper.setShowLoading(false);

      // Navigate to live stream viewer
      if (!mounted) return;
      context.push('/online_event_live/${event.id}');
    } catch (e) {
      AppHelper.setShowLoading(false);

      if (!mounted) return;
      String errorMessage = 'Failed to join event';

      if (e.toString().contains('resource-exhausted')) {
        errorMessage = 'This event has reached its 100 attendee limit.';
      } else if (e.toString().contains('permission-denied')) {
        errorMessage = 'You do not have a ticket for this event.';
      } else if (e.toString().contains('failed-precondition')) {
        errorMessage = 'Event has not started yet.';
      } else if (e.toString().contains('not-found')) {
        errorMessage = 'Event not found.';
      }

      AppHelper.showAlert(
        context: context,
        content: errorMessage,
      );
      debugPrint('Error joining event: $e');
    }
  }

  void _showTicketModal(EventModel event) {
    AppHelper.showPopup(
      context,
      TicketPurchaseModal(event: event, isOnline: event.isOnline),
      onPop: (val) {},
    );
  }

  Future<void> _showQRVerificationDialog(EventModel event) async {
    final uid = AuthService.me!.uid;

    try {
      // Fetch user's ticket for this event
      final ticketSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('tickets')
          .where('event.id', isEqualTo: event.id)
          .limit(1)
          .get();

      if (ticketSnapshot.docs.isEmpty) {
        if (!mounted) return;
        AppHelper.showAlert(
          context: context,
          content: 'You do not have a ticket for this event.',
        );
        return;
      }

      final ticketId = ticketSnapshot.docs.first.id;

      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text('Verify Your Ticket'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Getting your QR code...'),
              const SizedBox(height: 16),
              const CircularProgressIndicator(color: AppColors.primary),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: AppColors.primary)),
            ),
          ],
        ),
      );

      // Get QR code JWT token from Cloud Function
      final qrResult = await FirebaseFunctions.instance
          .httpsCallable('getTicketQR')
          .call(ticketId);

      final jwtToken = qrResult.data as String;

      if (!mounted) return;
      Navigator.pop(context);

      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text('Verify Your Ticket'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Scan this QR code to verify your ticket:'),
                const SizedBox(height: 16),
                SizedBox(
                  width: 220,
                  height: 220,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: QrImageView(data: jwtToken),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel', style: TextStyle(color: AppColors.primary)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _verifyQRAndJoin(event, ticketId, jwtToken);
              },
              child: const Text('Verify Ticket', style: TextStyle(color: AppColors.primary)),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      AppHelper.showAlert(
        context: context,
        content: 'Failed to load QR code. Please try again.',
      );
    }
  }

  Future<void> _verifyQRAndJoin(EventModel event, String ticketId, String jwtToken) async {
    final uid = AuthService.me!.uid;

    AppHelper.setShowLoading(true);

    try {
      // Call verifyTicketQR to mark ticket as used
      await FirebaseFunctions.instance
          .httpsCallable('verifyTicketQR')
          .call({
        'token': jwtToken,
        'eventId': event.id,
      });

      // Call joinOnlineEvent
      await FirebaseFunctions.instance
          .httpsCallable('joinOnlineEvent')
          .call({
        'eventId': event.id,
      });

      // Notify organizer
      try {
        await FirebaseFunctions.instance
            .httpsCallable('notifyAttendeeJoined')
            .call({
          'eventId': event.id,
          'attendeeId': uid,
          'attendeeName': AuthService.meDetail?.firstName ?? 'Guest',
        });
      } catch (e) {
        debugPrint('⚠️ Failed to send attendee joined notification: $e');
      }

      AppHelper.setShowLoading(false);

      // Navigate to live stream with ticket ID
      if (!mounted) return;
      context.push(
        '/online_event_live/${event.id}',
        extra: ticketId,
      );
    } catch (e) {
      AppHelper.setShowLoading(false);

      if (!mounted) return;
      String errorMessage = 'Failed to verify ticket';

      if (e.toString().contains('unauthenticated')) {
        errorMessage = 'QR code expired. Please try again.';
      } else if (e.toString().contains('permission-denied')) {
        errorMessage = 'This ticket has already been used.';
      } else if (e.toString().contains('not-found')) {
        errorMessage = 'Ticket not found.';
      }

      AppHelper.showAlert(
        context: context,
        content: errorMessage,
      );
    }
  }
}
