import 'package:cloud_firestore/cloud_firestore.dart';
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
  late Future<DocumentSnapshot> _eventFuture;

  @override
  void initState() {
    super.initState();
    _eventFuture = FirebaseFirestore.instance
        .collection('events')
        .doc(widget.eventId)
        .get();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
        appBar: const GlassAppBar(title: "Event Details"),
        body: SafeArea(
          top: false,
          child: FutureBuilder<DocumentSnapshot>(
            future: _eventFuture,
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
                                    top: 8,
                                    right: 8,
                                    child: Transform.rotate(
                                      angle: -0.2,
                                      child: CustomPaint(
                                        size: const Size(70, 90),
                                        painter: FreePriceLabelPainter(),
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
                                // Venue row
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
                  // Purchase Tickets button
                  if (event.status == 'editable' && event.payType != 'Free')
                    _buildBottomAction(event),
                ],
              );
            },
          ),
        ),
    );
  }

  Widget _buildBottomAction(EventModel event) {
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

  void _showTicketModal(EventModel event) {
    AppHelper.showPopup(context, TicketPurchaseModal(event: event),
        onPop: (val) {});
  }
}

/// Custom painter for the FREE price tag badge
class FreePriceLabelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2563EB) // Dark blue
      ..style = PaintingStyle.fill;

    final path = Path();

    // Price tag shape with transparent hole at top
    // Start from top-left, go around with rounded bottom corners
    const cornerRadius = 12.0;
    const holeRadius = 8.0;

    // Draw the main tag shape
    path.moveTo(holeRadius, 0);
    path.lineTo(size.width - holeRadius, 0);
    path.quadraticBezierTo(
      size.width,
      0,
      size.width,
      cornerRadius,
    );
    path.lineTo(size.width, size.height - cornerRadius);
    path.quadraticBezierTo(
      size.width,
      size.height,
      size.width - cornerRadius,
      size.height,
    );
    path.lineTo(cornerRadius, size.height);
    path.quadraticBezierTo(
      0,
      size.height,
      0,
      size.height - cornerRadius,
    );
    path.lineTo(0, cornerRadius);
    path.quadraticBezierTo(
      0,
      0,
      holeRadius,
      0,
    );

    // Cut out the hole at top (transparent)
    path.addOval(
      Rect.fromCircle(
        center: Offset(size.width / 2, -2),
        radius: holeRadius,
      ),
    );

    canvas.drawPath(path, paint);

    // Draw "FREE" text
    final textPainter = TextPainter(
      text: const TextSpan(
        text: 'FREE',
        style: TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        (size.width - textPainter.width) / 2,
        (size.height - textPainter.height) / 2 + 4,
      ),
    );
  }

  @override
  bool shouldRepaint(FreePriceLabelPainter oldDelegate) => false;
}
