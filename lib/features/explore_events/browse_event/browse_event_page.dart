import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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
        final hasPaidTicket = canAttendData['hasPaidTicket'] as bool? ?? false;

        // ✅ PRIVATE EVENTS: User accepted invitation
        if (event.visibility == 'private' && hasPaidTicket) {
          if (eventStarted) {
            // Event is live - show Join Event button
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: MyButton(
                      buttonText: "Join Event",
                      onPressed: () => _onAttendOnline(event),
                    ),
                  ),
                ],
              ),
            );
          } else {
            // Event hasn't started yet - show Join Event with alert
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: MyButton(
                      buttonText: "Join Event",
                      onPressed: () => _showEventNotStartedAlert(event),
                    ),
                  ),
                ],
              ),
            );
          }
        }

        // ✅ PAID PUBLIC EVENTS: User has ticket and event started
        if (canAttend && eventStarted) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: MyButton(
                    buttonText: "Join Event",
                    onPressed: () => _onAttendOnline(event),
                  ),
                ),
              ],
            ),
          );
        }

        // ✅ PAID PUBLIC EVENTS: User has ticket but event hasn't started
        if (hasPaidTicket && !eventStarted && event.visibility == 'public') {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: MyButton(
                    buttonText: "Join Event",
                    onPressed: () => _showEventNotStartedAlert(event),
                  ),
                ),
              ],
            ),
          );
        }

        // ✅ FREE PUBLIC EVENTS: Show Join button if attending
        if (event.visibility == 'public' && event.payType == 'Free' && hasPaidTicket) {
          if (eventStarted) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: MyButton(
                      buttonText: "Join Event",
                      onPressed: () => _onAttendOnline(event),
                    ),
                  ),
                ],
              ),
            );
          }
        }

        // For paid public events, show Purchase button if no ticket yet
        if (event.visibility == 'public' && event.payType != 'Free') {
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

    // Private: check if invited (user accepted invitation)
    if (event.visibility == 'private') {
      try {
        // Check if user has accepted invitation
        final invitationSnap = await FirebaseFirestore.instance
            .collection('events')
            .doc(event.id)
            .collection('invitations')
            .where('contact_id', isEqualTo: uid)
            .where('attending_status', isEqualTo: 'Attending')
            .limit(1)
            .get();

        // User can access if they accepted invitation OR already in recent attendees
        final isInvited = invitationSnap.docs.isNotEmpty ||
                         event.recentAttendees.any((a) => a.id == uid);

        // For private invited events: show button when:
        // - Event is live (eventStarted = true) OR
        // - User is invited/accepted (show button with "not started" alert)
        return {
          'canAttend': isInvited && eventStarted,
          'eventStarted': eventStarted,
          'hasPaidTicket': isInvited,  // ← This allows showing button with alert before event starts
        };
      } catch (e) {
        debugPrint('Error checking private event invitation: $e');
        return {
          'canAttend': false,
          'eventStarted': eventStarted,
          'hasPaidTicket': false,
        };
      }
    }

    // Public free: check if under 100 attendees
    if (event.payType == 'Free') {
      final canAttendNow = event.attendeeCount < 100 && eventStarted;
      final hasFreeTicket = event.attendeeCount < 100;
      return {
        'canAttend': canAttendNow,
        'eventStarted': eventStarted,
        'hasPaidTicket': hasFreeTicket,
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
          'hasPaidTicket': hasTicket,
        };
      } catch (e) {
        debugPrint('Error checking ticket: $e');
        return {
          'canAttend': false,
          'eventStarted': eventStarted,
          'hasPaidTicket': false,
        };
      }
    }

    return {
      'canAttend': false,
      'eventStarted': eventStarted,
      'hasPaidTicket': false,
    };
  }

  Future<void> _onAttendOnline(EventModel event) async {
    final uid = AuthService.me!.uid;

    // For all online events, add user to attendees if not already
    if (!event.recentAttendees.any((a) => a.id == uid)) {
      // For free events, check 100 attendee limit
      if (event.payType == 'Free' && event.attendeeCount >= 100) {
        AppHelper.showAlert(
          context: context,
          content: 'This event has reached its 100 attendee limit.',
        );
        return;
      }

      try {
        await FirebaseFirestore.instance
            .collection('events')
            .doc(event.id)
            .update({
          'attendee_count': FieldValue.increment(1),
          'recent_attendees': FieldValue.arrayUnion([
            {
              'id': uid,
              'avatar_url': AuthService.meDetail?.avatarUrl ?? '',
              'first_name': AuthService.meDetail?.firstName ?? '',
            }
          ]),
        });

        // If there's an active live stream, add user to its allowed_users
        try {
          final liveVideoSnap = await FirebaseFirestore.instance
              .collection('videos')
              .where('event_id', isEqualTo: event.id)
              .where('is_live', isEqualTo: true)
              .limit(1)
              .get();

          if (liveVideoSnap.docs.isNotEmpty) {
            await liveVideoSnap.docs.first.reference.update({
              'allowed_users': FieldValue.arrayUnion([uid]),
            });
          }
        } catch (e) {
          debugPrint('Failed to update live stream allowed_users: $e');
        }
      } catch (e) {
        if (!mounted) return;
        AppHelper.showAlert(
          context: context,
          content: 'Failed to join event',
        );
        return;
      }
    }

    // Notify organizer that attendee joined (for all online events: free or paid)
    try {
      await FirebaseFunctions.instance
          .httpsCallable('notifyAttendeeJoined')
          .call({
        'eventId': event.id,
        'attendeeId': uid,
        'attendeeName': AuthService.meDetail?.firstName ?? 'Guest',
      });
    } catch (e) {
      // Silently fail - notification is not critical to the join experience
      debugPrint('⚠️ Failed to send attendee joined notification: $e');
    }

    // Navigate to live stream viewer
    if (!mounted) return;
    context.push('/online_event_live/${event.id}');
  }

  void _showTicketModal(EventModel event) {
    AppHelper.showPopup(
      context,
      TicketPurchaseModal(event: event, isOnline: event.isOnline),
      onPop: (val) {},
    );
  }
}
