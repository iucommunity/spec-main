import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/slide_widget.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/models/user_model.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/glass_app_bar.dart';

class PrivateEventDetailPage extends StatefulWidget {
  final String eventId;
  const PrivateEventDetailPage({required this.eventId, super.key});

  @override
  State<PrivateEventDetailPage> createState() =>
      _PrivateEventDetailPageState();
}

class _PrivateEventDetailPageState extends State<PrivateEventDetailPage> {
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
    return Container(
      decoration: const BoxDecoration(gradient: AppGradients.background),
      child: Scaffold(
        backgroundColor: Colors.transparent,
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

              final eventData =
                  snapshot.data!.data() as Map<String, dynamic>;
              final event = EventModel.fromMap(eventData, widget.eventId);
              final isCancelled = event.status == 'cancelled';

              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  spacing: 24,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Image slider
                    if (event.imageUrls.isNotEmpty)
                      SlideWidget(imageUrls: event.imageUrls),
                    // Title
                    Text(
                      event.name,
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
                          borderRadius:
                              BorderRadius.circular(AppRadii.xs),
                          border: Border.all(
                            color:
                                AppColors.error.withValues(alpha: 0.2),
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
                    if (!isCancelled) _buildInvitationCount(),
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
                                  Text(
                                    event.venueTitle ?? "Venue Not Set",
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  if (event.fullAddress != null)
                                    Text(
                                      event.fullAddress!,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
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
                          onTap: () {
                            context.push(
                                '/browse_profile/${event.userId}');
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
                    if (event.description.isNotEmpty)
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
                            event.description,
                            style: const TextStyle(
                              fontSize: 16,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildInvitationCount() {
    return FutureBuilder<AggregateQuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('events')
          .doc(widget.eventId)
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
