import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:go_router/go_router.dart';
import 'package:iconly/iconly.dart';
import 'package:image_picker/image_picker.dart';
import 'package:omni_datetime_picker/omni_datetime_picker.dart';
import 'package:spectraven/common/components/action_button.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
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
import 'package:spectraven/features/my_events/event_detail/widgets/event_budget_widget.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/event_guest_widget.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/ticket_sales_widget.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/features/my_events/event_detail/widgets/venue_dropdown.dart';
import 'package:spectraven/features/video_feed/attached_videos.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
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
    final bool isEditable = event.userId == AuthService.me!.uid &&
        event.status == 'editable';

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
                    if (isEditable)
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

            // ── Title ──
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
              if (isEditable)
                WidgetSpan(
                    child: _buildEditButton(
                        onTap: () => onEditTitle(event))),
            ])),

            // ── Attendees ──
            EventAttendeesWidget(
              eventId: widget.eventId,
              attendeeCount: event.attendeeCount,
              recentAttendees: event.recentAttendees,
              showViewAll: true,
              avatarRadius: 16,
            ),

            // ── Date/time & venue ──
            Column(
              spacing: 8,
              children: [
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
                        if (isEditable)
                          WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: _buildEditButton(
                                  onTap: () => onEditDateTime(event))),
                      ])),
                    ),
                  ],
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(IconlyLight.location,
                        size: 20, color: AppColors.textSecondary),
                    const SizedBox(width: 8),
                    Expanded(child: _buildVenue(event, isEditable)),
                  ],
                ),
              ],
            ),

            // ── Description ──
            Column(
                spacing: 8,
                crossAxisAlignment: CrossAxisAlignment.start,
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
                    if (isEditable)
                      WidgetSpan(
                          child: _buildEditButton(
                              onTap: () => onEditDescription(event))),
                  ])),
                ]),

            // ── Event Videos ──
            _buildEventVideoSection(event),

            // ── Sections ──
            if (event.status == 'editable')
              EventTasksWidget(
                event: event,
                isEditable: isEditable,
              ),
            EventBudgetWidget(
              event: event,
              isEditable: isEditable,
            ),
            if (event.payType != 'Free')
              event.visibility == "private"
                  ? EventGuestWidget(event: event)
                  : TicketSalesWidget(event: event),
          ],
        ),
      )),
    ]);
  }

  Widget _buildEventVideoSection(EventModel event) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        const Text(
          'Event Videos',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        // Video count + pending approval
        _buildVideoCountAndPending(event),
        // Record Event Video button (organizer only)
        if (isEditable)
          GestureDetector(
            onTap: () => context.push('/record_video', extra: {
              'eventId': event.id,
              'eventName': event.name,
            }),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: AppGradients.primary,
                borderRadius: BorderRadius.circular(AppRadii.md),
                boxShadow: AppEffects.glowShadow,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  Icon(Icons.videocam_rounded, size: 20, color: Colors.white),
                  Text(
                    'Record Event Video',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildVideoCountAndPending(EventModel event) {
    final me = AuthService.me!.uid;
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('videos')
          .where('event_id', isEqualTo: event.id)
          .where(Filter.or(
            Filter('who_can_see', isEqualTo: 'everyone'),
            Filter('user.id', isEqualTo: me),
            Filter('allowed_users', arrayContains: me),
          ))
          .get(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final allVideos = docs
            .map((doc) =>
                VideoModel.fromJson(doc.data() as Map<String, dynamic>, doc.id))
            .toList();
        final count = allVideos.length;
        final pendingVideos = allVideos
            .where((v) => v.publishStatus == 'pending_approval')
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final publishedVideos = allVideos
            .where((v) => v.publishStatus == 'approved')
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            // Video count indicator
            GestureDetector(
              onTap: count > 0
                  ? () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => AttachedVideos(eventId: event.id),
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
                      count > 0
                          ? Icons.videocam_rounded
                          : Icons.videocam_off_outlined,
                      size: 20,
                      color: count > 0
                          ? AppColors.success
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        count > 0
                            ? '$count video${count == 1 ? '' : 's'} uploaded'
                            : 'No videos yet',
                        style: TextStyle(
                          fontSize: 15,
                          color: count > 0
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    if (count > 0)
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
            // Published videos with delete option
            if (isEditable && publishedVideos.isNotEmpty) ...[
              Text(
                'Published Videos (${publishedVideos.length})',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              ...publishedVideos.map((video) => _buildPublishedVideoRow(video)),
            ],
          ],
        );
      },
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
                Text(
                  '${video.user.firstName} ${video.user.lastName}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
            onTap: () => _deleteVideo(video.id),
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

  Widget _buildPublishedVideoRow(VideoModel video) {
    final isOrganizerVideo = video.user.id == AuthService.me!.uid;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        border: Border.all(color: AppColors.glassBorder),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  isOrganizerVideo
                      ? 'Ad Video'
                      : '${video.user.firstName} ${video.user.lastName}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  video.description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _deleteVideo(video.id),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(IconlyLight.delete,
                  size: 18, color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _approveVideo(String videoId) async {
    AppHelper.setShowLoading(true);
    try {
      await VideoService.approveVideo(videoId);
    } catch (e) {
      if (mounted) {
        AppHelper.showAlert(
            context: context, content: 'Failed to approve video');
      }
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  Future<void> _deleteVideo(String videoId) async {
    final result = await AppHelper.showAlert(
      context: context,
      title: 'Delete Video',
      content: 'Are you sure you want to delete this video?',
      showCancelButton: true,
    );
    if (result == 'Cancel' || result == null) return;
    AppHelper.setShowLoading(true);
    try {
      await VideoService.deleteVideo(videoId);
    } catch (e) {
      if (mounted) {
        AppHelper.showAlert(
            context: context, content: 'Failed to delete video');
      }
    } finally {
      AppHelper.setShowLoading(false);
    }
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
        Wrap(children: [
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
        if (event.fullAddress != null)
          Text(
            event.fullAddress!,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textMuted,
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
