import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:image_picker/image_picker.dart';
import 'package:omni_datetime_picker/omni_datetime_picker.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/common/widgets/event_attendees_widget.dart';
import 'package:spectraven/core/services/firebase_service.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/event_task_widget.dart';
import 'package:spectraven/common/widgets/event_widget/venue_select_mode.dart';
import 'package:spectraven/common/widgets/no_data_widget.dart';
import 'package:spectraven/common/widgets/qr_scanner.dart';
import 'package:spectraven/common/widgets/slide_widget.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/services/event_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/app_scaffold.dart';
import 'package:spectraven/design/widgets/glass_card.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/event_budget_widget.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/event_guest_widget.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/ticket_sales_widget.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/venue_dropdown.dart';
import 'package:spectraven/features/video_feed/attached_videos.dart';
import 'package:spectraven/features/video_feed/live_video/live_video_record.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_item_page.dart';
import 'package:spectraven/core/services/video_service.dart';

class MyEventDetailPage extends StatefulWidget {
  final String eventId;
  const MyEventDetailPage({required this.eventId, super.key});
  @override
  State<MyEventDetailPage> createState() => _MyEventDetailPageState();
}

class _MyEventDetailPageState extends State<MyEventDetailPage> {
  late Stream<DocumentSnapshot> stream;
  EventModel? _currentEvent;
  bool isEditable = false;
  int _videoRefreshKey = 0;

  @override
  void initState() {
    super.initState();
    stream = FirebaseFirestore.instance
        .collection('events')
        .doc(widget.eventId)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        EventModel? event;
        bool editable = false;
        if (snapshot.hasData && snapshot.data!.exists) {
          event = EventModel.fromMap(
            snapshot.data!.data() as Map<String, dynamic>,
            widget.eventId,
          );
          _currentEvent = event;
          editable = event.userId == AuthService.me!.uid &&
              event.status == 'editable';
          isEditable = editable;
        }

        return AppScaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            title: const Text(
              'Event Detail',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            iconTheme: const IconThemeData(color: AppColors.textPrimary),
            actions: [
              if (editable &&
                  event != null &&
                  event.visibility == 'public' &&
                  event.payType != null &&
                  event.payType != 'Free')
                IconButton(
                  onPressed: () => _showQrScanner(event!),
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 24),
                ),
              if (editable && event != null)
                IconButton(
                  onPressed: () => onDelete(event!),
                  icon: const Icon(IconlyLight.delete, size: 24),
                ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: event == null
                ? const NoDataWidget()
                : _buildEventContent(event),
          ),
        );
      },
    );
  }

  Widget _buildEventContent(EventModel event) {
    final bool isOwner = event.userId == AuthService.me!.uid &&
        event.status == 'editable';
    final bool canEditAll = isOwner &&
        event.start.difference(DateTime.now()).inDays >= 2;

    return Column(children: [
      Expanded(
          child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          spacing: 24,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image slider ──
            if (event.imageUrls.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.md),
                child: Stack(
                  children: [
                    SlideWidget(imageUrls: event.imageUrls),
                    if (canEditAll)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor:
                                Colors.black.withValues(alpha: 0.4),
                          ),
                          onPressed: () => onEditImages(event),
                          icon: const Icon(
                            IconlyLight.edit,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

            // ── Box 1: Title + Date/Time + Venue ──
            GlassCardLite(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  // Title
                  RichText(
                      text: TextSpan(children: [
                    TextSpan(
                      text: event.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (canEditAll)
                      WidgetSpan(
                          child: _buildEditButton(
                              onTap: () => onEditTitle(event))),
                  ])),
                  // Date/time row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(IconlyLight.calendar,
                          size: 20, color: AppColors.textSecondary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RichText(
                            text: TextSpan(children: [
                          TextSpan(
                            text: formatDateTimeRange(
                                event.start, event.end),
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (canEditAll)
                            WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: _buildEditButton(
                                    onTap: () => onEditDateTime(event))),
                        ])),
                      ),
                    ],
                  ),
                  // Venue row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(IconlyLight.location,
                          size: 20, color: AppColors.textSecondary),
                      const SizedBox(width: 8),
                      Expanded(child: _buildVenue(event,
                          canEditAll || (isOwner && (event.venueId == null || event.venueId!.isEmpty)))),
                    ],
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
                    'About Event',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  RichText(
                      text: TextSpan(children: [
                    TextSpan(
                      text: event.description,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    if (canEditAll)
                      WidgetSpan(
                          child: _buildEditButton(
                              onTap: () => onEditDescription(event))),
                  ])),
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

            // ── Booked Services (Catering & Decoration) ──
            if (canEditAll)
              _buildBookedServicesSection(event),

            // ── Tasks ──
            if (event.status == 'editable')
              EventTasksWidget(
                event: event,
                isEditable: isOwner,
              ),

            // ── Budget ──
            EventBudgetWidget(
              event: event,
              isEditable: isOwner,
            ),

            // ── Ticket Sales / Guests ──
            if (event.payType != 'Free')
              event.visibility == "private"
                  ? EventGuestWidget(event: event)
                  : TicketSalesWidget(event: event),

            // ── Event Videos (after ticket sales) ──
            _buildEventVideoSection(event),
          ],
        ),
      )),
      // Bottom action: Start Event button for online events
      if (event.isOnline && isOwner)
        _buildStartEventButton(event),
    ]);
  }

  Widget _buildStartEventButton(EventModel event) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: MyButton(
        buttonText: "Start Event",
        onPressed: () => _onStartEventClicked(event),
      ),
    );
  }

  Future<void> _onStartEventClicked(EventModel event) async {
    final timeUntilStart = event.start.difference(DateTime.now()).inMinutes;

    // Check if it's at least 2 minutes before the event starts
    if (timeUntilStart > 2) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text('Too Early'),
          content: Text(
            'You can start the online event up to 2 minutes before the scheduled start time. '
            'Event starts in $timeUntilStart minutes.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK', style: TextStyle(color: AppColors.primary)),
            ),
          ],
        ),
      );
      return;
    }

    // Event has already started or is within 2 minutes - allow starting
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LiveVideoRecord(
        setting: {
          'description': event.name,
          'allowComments': true,
          // For online events, always use 'private' and rely on allowed_users for access control
          // This ensures paid/private events don't allow public access
          'whoCanSee': event.isOnline ? 'private' : (event.visibility == 'private' ? 'private' : 'everyone'),
          'allowedUsers': event.recentAttendees.map((a) => a.id).toList(),
          'eventId': event.id,
        },
      ),
    ));
  }

  Widget _buildEventVideoSection(EventModel event) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        // Header with Record Ad Video button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Event Videos',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            if (isEditable)
              GestureDetector(
                onTap: () => context.push('/record_video', extra: {
                  'eventId': event.id,
                  'eventName': event.name,
                }),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: AppGradients.primary,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      Icon(Icons.videocam_outlined,
                          size: 14, color: Colors.white),
                      Text(
                        'Record Ad Video',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        // Video count + pending approval
        _buildVideoCountAndPending(event),
      ],
    );
  }

  Widget _buildVideoCountAndPending(EventModel event) {
    final me = AuthService.me!.uid;
    return StreamBuilder<QuerySnapshot>(
      key: ValueKey('videos_$_videoRefreshKey'),
      stream: FirebaseFirestore.instance
          .collection('videos')
          .where('event_id', isEqualTo: event.id)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final allVideos = docs
            .map((doc) {
              final data = doc.data() as Map<String, dynamic>;

              // CRITICAL: Skip ALL live streams - they should NEVER appear in ad videos
              final isLive = data['is_live'] == true;
              final videoStatus = data['video_status'] as String?;
              final isLiveStatus = videoStatus != null &&
                  (videoStatus.contains('live') || videoStatus.contains('processing'));

              if (isLive || isLiveStatus) return null;

              // Only include videos user has permission to see
              final whoCanSee = data['who_can_see'];
              final userId = data['user']?['id'];
              final allowedUsers = (data['allowed_users'] as List<dynamic>?)?.cast<String>() ?? [];

              final hasPermission = whoCanSee == 'everyone' ||
                  userId == me ||
                  allowedUsers.contains(me);

              if (!hasPermission) return null;

              return VideoModel.fromJson(data, doc.id);
            })
            .whereType<VideoModel>()
            .toList();

        // Split: ad videos (organizer's) vs attendee feeds
        final adVideos = allVideos
            .where((v) => v.user.id == me && v.publishStatus == 'approved')
            .toList();
        final feedVideos = allVideos
            .where((v) => v.user.id != me && v.publishStatus == 'approved')
            .toList();
        final feedCount = feedVideos.length;
        final pendingVideos = allVideos
            .where((v) => v.publishStatus == 'pending_approval')
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            // Ad videos (organizer's own) — horizontal scroll
            if (adVideos.isNotEmpty)
              SizedBox(
                height: 240,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: adVideos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => _buildAdVideoCard(adVideos[i]),
                ),
              ),

            // Feed count indicator — taps to AttachedVideos (attendee videos)
            GestureDetector(
              onTap: feedCount > 0
                  ? () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => AttachedVideos(
                          eventId: event.id,
                          organizerId: event.userId,
                        ),
                      ))
                  : null,
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.glassFillLight,
                  border: Border.all(color: AppColors.glassBorder),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Row(
                  children: [
                    Icon(
                      feedCount > 0
                          ? Icons.video_library_rounded
                          : Icons.video_library_outlined,
                      size: 20,
                      color: feedCount > 0
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        feedCount > 0
                            ? '$feedCount Video Feed${feedCount == 1 ? '' : 's'}'
                            : 'No video feeds yet',
                        style: TextStyle(
                          fontSize: 15,
                          color: feedCount > 0
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    if (feedCount > 0)
                      const Icon(IconlyLight.arrow_right_2,
                          size: 16, color: AppColors.textMuted),
                  ],
                ),
              ),
            ),

            // Pending approval section
            if (isEditable && pendingVideos.isNotEmpty) ...[
              Text(
                'Pending Approval (${pendingVideos.length})',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.warning,
                ),
              ),
              ...pendingVideos.map((video) => _buildPendingVideoRow(video)),
            ],
          ],
        );
      },
    );
  }

  Widget _buildAdVideoCard(VideoModel video) {
    return _AdVideoCardExpandable(
      video: video,
      displayMode: VideoDisplayMode.heartCommentOnly,
    );
  }

  Widget _buildPendingVideoRow(VideoModel video) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        children: [
          // Video info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Flexible(
                      child: Text(
                        '${video.user.firstName} ${video.user.lastName}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    _buildStatusBadge('Awaiting Approval', AppColors.warning),
                  ],
                ),
                Text(
                  video.description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Approve button
          GestureDetector(
            onTap: () => _approveVideo(video.id),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded,
                  size: 20, color: AppColors.success),
            ),
          ),
          const SizedBox(width: 4),
          // Reject/delete button
          GestureDetector(
            onTap: () => _rejectVideo(video.id),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close_rounded,
                  size: 20, color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildStatusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Future<void> _approveVideo(String videoId) async {
    AppHelper.setShowLoading(true);
    try {
      await VideoService.approveVideo(videoId);
      if (mounted) setState(() => _videoRefreshKey++);
    } catch (e) {
      if (mounted) {
        AppHelper.showAlert(
            context: context, content: 'Failed to approve video');
      }
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  Future<void> _rejectVideo(String videoId) async {
    final result = await AppHelper.showAlert(
      context: context,
      title: 'Decline Video',
      content: 'Are you sure you want to decline and delete this video?',
      showCancelButton: true,
    );
    if (result == 'Cancel' || result == null) return;
    AppHelper.setShowLoading(true);
    try {
      await VideoService.rejectVideo(videoId);
      if (mounted) setState(() => _videoRefreshKey++);
    } catch (e) {
      if (mounted) {
        AppHelper.showAlert(
            context: context, content: 'Failed to decline video');
      }
    } finally {
      AppHelper.setShowLoading(false);
    }
  }


  Widget _buildBookedServicesSection(EventModel event) {
    return GlassCardLite(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          const Text(
            'Services',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          // Catering
          _buildServiceRow(
            icon: Icons.restaurant_rounded,
            label: 'Catering',
            isBooked: event.cateringId != null,
            onBrowse: () => context.push('/marketplace/caterings'),
            onView: event.cateringId != null
                ? () => context.push('/marketplace/caterings/${event.cateringId}')
                : null,
          ),
          // Decoration
          _buildServiceRow(
            icon: Icons.palette_rounded,
            label: 'Decoration',
            isBooked: event.decorationId != null,
            onBrowse: () => context.push('/marketplace/decorations'),
            onView: event.decorationId != null
                ? () => context.push('/marketplace/decorations/${event.decorationId}')
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildServiceRow({
    required IconData icon,
    required String label,
    required bool isBooked,
    required VoidCallback onBrowse,
    VoidCallback? onView,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (isBooked) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: const Text(
                'Booked',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.success,
                ),
              ),
            ),
            if (onView != null) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onView,
                child: const Text(
                  'View',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ] else
            GestureDetector(
              onTap: onBrowse,
              child: const Text(
                'Browse',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEditButton({required VoidCallback onTap}) {
    return GestureDetector(
        onTap: onTap,
        child: const Padding(
            padding: EdgeInsets.only(left: 8),
            child: Icon(
              IconlyLight.edit,
              size: 20,
              color: AppColors.primary,
            )));
  }

  Widget _buildVenue(EventModel event, bool isEditable) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Wrap(children: [
                Text(
                  event.venueTitle ?? "Venue Not Set",
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (isEditable && event.venueId == null)
                  _buildEditButton(onTap: () => _showVenueSelection()),
              ]),
            ),
            if (event.venueId != null && event.isCustomVenue != true)
              GestureDetector(
                onTap: () => context.push(
                    '/marketplace/venues/${event.venueId}'),
                child: const Text(
                  'View Venue',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
        if (event.fullAddress != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              event.fullAddress!,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
          ),
        if (isEditable && event.venueId != null)
          _buildEditButton(onTap: () => _showVenueSelection()),
      ],
    );
  }

  void _showVenueSelection() {
    AppHelper.showPopup(
      context,
      const VenueModeSelectionDialog(),
      onPop: (val) {
        if (val == 'custom') {
          AppHelper.showPopup(
            context,
            Builder(
              builder: (context) => VenueDropdown(
                nextEventPage: () {},
                setCustomVenue: _updateVenue,
              ),
            ),
          );
        } else if (val == 'marketplace') {
          context.push('/marketplace/venues');
        }
      },
    );
  }

  Future<void> _updateVenue(String venueId) async {
    AppHelper.setShowLoading(true);
    try {
      await EventService.updateVenue(true, widget.eventId, venueId);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      AppHelper.showAlert(context: context, content: 'Failed to update venue');
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  // MARK: - Delete Event

  onDelete(EventModel event) async {
    var result = await AppHelper.showAlert(
        barrierDismissible: false,
        context: context,
        title: 'Cancel Event',
        content: 'Are you sure you want to cancel this event?',
        showCancelButton: true);
    if (result == "Cancel" || result == null) return;
    if (event.visibility == 'public' && event.payType != 'Free') {
      result = await AppHelper.showAlert(
          context: context,
          barrierDismissible: false,
          content:
              'This event is on-chain. Are you sure you want to cancel?');
      if (result == "Cancel") return;
    }
    if (event.visibility == 'private') {
      AppHelper.setShowLoading(true);
      try {
        await FirebaseFunctions.instance
            .httpsCallable('cancelPrivateEvent')
            .call({'eventId': event.id});
        Navigator.pop(context);
      } catch (e) {
        AppHelper.showAlert(
          context: context,
          content: 'Failed to delete event',
        );
      } finally {
        AppHelper.setShowLoading(false);
      }
    } else {
      AppHelper.setShowLoading(true);
      try {
        await FirebaseFunctions.instance
            .httpsCallable('cancelEventDirect')
            .call({
          'contractAddress': event.contractAddress,
          'eventId': event.id,
        });
        Navigator.pop(context);
      } on FirebaseFunctionsException catch (e) {
        AppHelper.showAlert(context: context, content: e.message);
      } catch (e) {
        AppHelper.showAlert(context: context, content: 'Failed to cancel');
      } finally {
        AppHelper.setShowLoading(false);
      }
    }
  }

  void _showQrScanner(EventModel event) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      builder: (_) => QrScanner(eventId: event.id),
    );
  }

  // MARK: - Edit handlers

  void onEditTitle(EventModel event) {
    AppHelper.setShowLoading(true);
    try {
      final TextEditingController controller = TextEditingController();
      controller.text = event.name;
      AppHelper.showPopup(
        context,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Event Title",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            MyInput(
              controller: controller,
              autofocus: true,
              placeholder: "Enter title",
            ),
            const SizedBox(height: 20),
            Row(
              spacing: 16,
              children: [
                Expanded(
                    child: ActionButton(
                  onPressed: () =>
                      Navigator.of(context).pop(controller.text.trim()),
                  buttonText: "OK",
                )),
                Expanded(
                    child: ActionButton(
                  isActive: false,
                  buttonText: "Cancel",
                  onPressed: () {
                    context.pop();
                  },
                )),
              ],
            ),
          ],
        ),
        onPop: (value) {
          if (value != null) {
            FirebaseFirestore.instance
                .collection('events')
                .doc(event.id)
                .update({'name': value});
          }
        },
      );
    } catch (e) {
      AppHelper.showAlert(
          context: context, content: 'Failed to update event title');
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  void onEditDescription(EventModel event) {
    AppHelper.setShowLoading(true);
    try {
      final TextEditingController controller = TextEditingController();
      controller.text = event.description;
      AppHelper.showPopup(
        context,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Event Description",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            MyInput(
              multiline: true,
              keyboardType: TextInputType.multiline,
              controller: controller,
              autofocus: true,
              placeholder: "Enter description",
            ),
            const SizedBox(height: 20),
            Row(
              spacing: 16,
              children: [
                Expanded(
                    child: ActionButton(
                  onPressed: () =>
                      Navigator.of(context).pop(controller.text.trim()),
                  buttonText: "OK",
                )),
                Expanded(
                    child: ActionButton(
                  isActive: false,
                  buttonText: "Cancel",
                  onPressed: () => Navigator.of(context).pop(),
                )),
              ],
            ),
          ],
        ),
        onPop: (value) {
          if (value != null) {
            FirebaseFirestore.instance
                .collection('events')
                .doc(event.id)
                .update({'description': value});
          }
        },
      );
    } catch (e) {
      AppHelper.showAlert(
          context: context, content: 'Failed to update event title');
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  void onEditDateTime(EventModel event) async {
    final now = DateTime.now();
    final result = await showOmniDateTimeRangePicker(
      context: context,
      startInitialDate: event.start.isAfter(now) ? event.start : now,
      startFirstDate: now,
      endInitialDate: event.end.isAfter(now) ? event.end : now.add(const Duration(hours: 1)),
      endFirstDate: now,
      isForceEndDateAfterStartDate: true,
      startWidget: const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text('Start Date & Time',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
      endWidget: const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text('End Date & Time',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
    );
    if (result == null || result.length < 2 || !mounted) return;

    var pickedStart = result[0];
    var pickedEnd = result[1];

    // If same day and end time <= start time, bump to start + 15 min
    if (pickedEnd.year == pickedStart.year &&
        pickedEnd.month == pickedStart.month &&
        pickedEnd.day == pickedStart.day &&
        !pickedEnd.isAfter(pickedStart)) {
      pickedEnd = pickedStart.add(const Duration(minutes: 15));
    }

    final start = Timestamp.fromDate(pickedStart);
    final end = Timestamp.fromDate(pickedEnd);
    AppHelper.setShowLoading(true);
    try {
      if (event.visibility == 'private') {
        await EventService.updateEventDateTime(widget.eventId, start, end);
      } else {
        try {
          await FirebaseFunctions.instance
              .httpsCallable('updateTimeDirect')
              .call({
            'contractAddress': event.contractAddress,
            'eventId': widget.eventId,
            'start': start.seconds * 1000,
            'end': end.seconds * 1000,
          });
        } on FirebaseFunctionsException catch (e) {
          AppHelper.showAlert(context: context, content: e.message);
        } catch (e) {
          AppHelper.showAlert(
              context: context, content: 'Failed to update time');
        }
      }
    } catch (e) {
      AppHelper.showAlert(
          context: context, content: 'Failed to update event title');
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  void onEditVenue(EventModel event) {
    _showVenueSelection();
  }

  void onEditImages(EventModel event) async {
    AppHelper.setShowLoading(true);
    try {
      final images = (await ImagePicker().pickMultiImage()).take(4);
      if (images.isNotEmpty) {
        final urls = await FirebaseService.storeImagesAndGetUrl(
            images.map((file) => file.path).toList(), 'events/${event.id}');
        if (urls.isEmpty) {
          throw Exception('Failed to upload images');
        }
        await FirebaseFirestore.instance
            .collection('events')
            .doc(event.id)
            .update({'image_urls': urls});
      }
    } catch (e) {
      AppHelper.showAlert(context: context, content: 'Failed to update images');
    } finally {
      AppHelper.setShowLoading(false);
    }
  }
}

class _AdVideoCardExpandable extends StatefulWidget {
  final VideoModel video;
  final VideoDisplayMode displayMode;
  const _AdVideoCardExpandable({
    required this.video,
    required this.displayMode,
  });

  @override
  State<_AdVideoCardExpandable> createState() =>
      _AdVideoCardExpandableState();
}

class _AdVideoCardExpandableState extends State<_AdVideoCardExpandable> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    final thumbUrl = video.thumbUrl;
    final hasThumb = thumbUrl != null && thumbUrl.isNotEmpty;
    final isReady = video.playbackId != null && video.playbackId!.isNotEmpty;
    final desc = video.description;
    final words = desc.split(RegExp(r'\s+'));
    final isLong = words.length > 30;
    final displayText =
        isLong && !_expanded ? '${words.take(30).join(' ')}...' : desc;

    return GestureDetector(
      onTap: isReady
          ? () {
              showCupertinoModalPopup(
                context: context,
                useRootNavigator: true,
                builder: (_) => VideoItemPage(
                  video: video,
                  play: true,
                  displayMode: widget.displayMode,
                ),
              );
            }
          : null,
      child: Container(
        width: 250,
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Thumbnail with Ad badge
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadii.md),
              ),
              child: Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: hasThumb
                        ? CachedNetworkImage(
                            imageUrl: thumbUrl,
                            fit: BoxFit.cover,
                            memCacheHeight: 400,
                            errorWidget: (_, __, ___) => Container(
                              color: AppColors.surface,
                              child: const Icon(Icons.videocam,
                                  size: 40, color: AppColors.textMuted),
                            ),
                          )
                        : Container(
                            color: AppColors.surface,
                            child: const Icon(Icons.videocam,
                                size: 40, color: AppColors.textMuted),
                          ),
                  ),
                  // Play overlay or Processing indicator
                  Positioned.fill(
                    child: Center(
                      child: isReady
                          ? Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.5),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.play_arrow_rounded,
                                  size: 28, color: Colors.white),
                            )
                          : Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(AppRadii.sm),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Processing...',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                  // Ad badge
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(AppRadii.xs),
                      ),
                      child: const Text(
                        'Ad',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Info section
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Text(
                    displayText,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                      height: 1.3,
                    ),
                  ),
                  if (isLong)
                    GestureDetector(
                      onTap: () => setState(() => _expanded = !_expanded),
                      child: Text(
                        _expanded ? 'less' : 'more',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      const Icon(IconlyLight.heart,
                          size: 16, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        video.totalLikes.toString(),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
