import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/components/loading_bar.dart';
import 'package:spectraven/core/models/live_stream_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/video_feed/watch_video/video_model.dart';
import 'package:spectraven/features/video_feed/watch_video/widgets/video_item_page.dart';

class OnlineEventLiveView extends StatefulWidget {
  final String eventId;
  const OnlineEventLiveView({required this.eventId, super.key});

  @override
  State<OnlineEventLiveView> createState() => _OnlineEventLiveViewState();
}

class _OnlineEventLiveViewState extends State<OnlineEventLiveView> {
  bool _hasShownFinishedAlert = false;

  @override
  void initState() {
    super.initState();
    // Add current user to active viewers when entering
    _addActiveViewer();
  }

  @override
  void dispose() {
    // Remove current user from active viewers when leaving
    _removeActiveViewer();
    super.dispose();
  }

  Future<void> _addActiveViewer() async {
    try {
      final uid = AuthService.me!.uid;
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      final userData = userDoc.data() as Map<String, dynamic>? ?? {};
      final userName = userData['first_name'] as String? ?? '';
      final userAvatarUrl = userData['profile_image'] as String? ?? '';

      // Add to active viewers
      await FirebaseFirestore.instance
          .collection('events')
          .doc(widget.eventId)
          .collection('active_viewers')
          .doc(uid)
          .set({
            'user_id': uid,
            'joined_at': FieldValue.serverTimestamp(),
          });

      // Also add to recent_attendees for free events
      await FirebaseFirestore.instance
          .collection('events')
          .doc(widget.eventId)
          .update({
            'recent_attendees': FieldValue.arrayUnion([
              {
                'id': uid,
                'name': userName,
                'avatar_url': userAvatarUrl,
              }
            ])
          });
    } catch (e) {
      debugPrint('Error adding active viewer: $e');
    }
  }

  Future<void> _removeActiveViewer() async {
    try {
      final uid = AuthService.me!.uid;
      // Remove from active viewers
      await FirebaseFirestore.instance
          .collection('events')
          .doc(widget.eventId)
          .collection('active_viewers')
          .doc(uid)
          .delete();

      // Also remove from recent_attendees
      final eventDoc = await FirebaseFirestore.instance
          .collection('events')
          .doc(widget.eventId)
          .get();
      final eventData = eventDoc.data() as Map<String, dynamic>? ?? {};
      final recentAttendees = (eventData['recent_attendees'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>()
          .where((attendee) => attendee['id'] != uid)
          .toList();

      await FirebaseFirestore.instance
          .collection('events')
          .doc(widget.eventId)
          .update({
            'recent_attendees': recentAttendees
          });
    } catch (e) {
      debugPrint('Error removing active viewer: $e');
    }
  }

  Future<bool> _checkAttendeePermission(Map<String, dynamic> eventData) async {
    final uid = AuthService.me!.uid;
    final visibility = eventData['visibility'] as String?;
    final payType = eventData['pay_type'] as String?;

    debugPrint('===== DEBUG: _checkAttendeePermission =====');
    debugPrint('User UID: $uid');
    debugPrint('Event visibility: $visibility');
    debugPrint('Event organizer (user_id): ${eventData['user_id']}');

    // If organizer is viewing, always allow
    final isOrganizer = eventData['user_id'] == uid;
    debugPrint('Is Organizer: $isOrganizer');
    if (isOrganizer) return true;

    // Private events: check if user has accepted invitation
    if (visibility == 'private') {
      try {
        // Check if user has accepted invitation (doc ID is the user's UID)
        final invitationDoc = await FirebaseFirestore.instance
            .collection('events')
            .doc(widget.eventId)
            .collection('invitations')
            .doc(uid)
            .get();

        debugPrint('Invitation Document Exists: ${invitationDoc.exists}');
        if (invitationDoc.exists) {
          final invData = invitationDoc.data() as Map<String, dynamic>;
          final attendingStatus = invData['attending_status'] as String?;
          final contactId = invData['contact_id'] as String?;
          final invitedBy = invData['invited_by'] as String?;
          debugPrint('Invitation contact_id: $contactId');
          debugPrint('Invitation invited_by: $invitedBy');
          debugPrint('Invitation attending_status: $attendingStatus');
          debugPrint('Has Accepted Invitation: ${attendingStatus == 'Attending'}');
          return attendingStatus == 'Attending';
        }
        debugPrint('Has Accepted Invitation: false');
        return false;
      } catch (e) {
        debugPrint('Error checking private event invitation: $e');
        return false;
      }
    }

    // Public paid events: check if user is in recent_attendees
    if (visibility == 'public' && payType != 'Free') {
      try {
        final recentAttendees = (eventData['recent_attendees'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();
        final isInRecentAttendees = recentAttendees.any((a) => a['id'] == uid);

        debugPrint('Public Paid Event - Recent Attendees Count: ${recentAttendees.length}');
        debugPrint('Is In Recent Attendees: $isInRecentAttendees');
        return isInRecentAttendees;
      } catch (e) {
        debugPrint('Error checking recent attendees: $e');
        return false;
      }
    }

    // Public free events: check attendee count (first 100 only)
    if (visibility == 'public' && payType == 'Free') {
      final attendeeCount = (eventData['attendee_count'] as int?) ?? 0;
      final isIn100Attendees = attendeeCount < 100;
      debugPrint('Public Free Event - Attendee Count: $attendeeCount');
      debugPrint('Is In First 100 Attendees: $isIn100Attendees');
      if (!isIn100Attendees) {
        debugPrint('Over 100th attendee - Not allowed');
        return false;
      }
      debugPrint('Public Free Event - Allowed');
      debugPrint('=========================================');
      return true;
    }

    // Public events (other types) - allowed
    debugPrint('Public Event - Allowed');
    debugPrint('=========================================');
    return true;
  }

  Widget _buildVideoStream(BuildContext context) {
    debugPrint('===== DEBUG: _buildVideoStream =====');
    debugPrint('Current User UID: ${AuthService.me?.uid}');
    debugPrint('Event ID: ${widget.eventId}');
    debugPrint('=====================================');

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('events')
          .doc(widget.eventId)
          .collection('live_streams')
          .where('status', isEqualTo: 'live')
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('❌ Stream Error: ${snapshot.error}');
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingOverlay();
        }

        if (!snapshot.hasData ||
            snapshot.data!.docs.isEmpty ||
            snapshot.hasError) {
          return Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.videocam_off_rounded,
                    size: 48,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Event hasn't started yet",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Check back when the organizer goes live",
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textMuted,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  const SizedBox(
                    width: 32,
                    height: 32,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final streamDoc = snapshot.data!.docs.first;
        final streamData = streamDoc.data() as Map<String, dynamic>;
        final liveStream = LiveStreamModel.fromJson(streamData, streamDoc.id);

        // Create a VideoModel-compatible object for display
        final video = VideoModel(
          id: liveStream.id,
          description: streamData['description'] ?? '',
          eventId: liveStream.eventId,
          playbackId: liveStream.playbackId,
          whoCanSee: streamData['who_can_see'] ?? 'everyone',
          assetId: null,
          allowComments: streamData['allow_comments'] ?? false,
          createdAt: liveStream.createdAt,
          allowedUsers: liveStream.allowedUsers,
          user: VideoUserModel(
            id: liveStream.organizerId,
            firstName: '',
            lastName: '',
            avatarUrl: '',
          ),
          totalLikes: 0,
          score: 0.0,
          type: 'live',
          thumbUrl: null,
        );

        return VideoItemPage(
          video: video,
          play: true,
          showLive: true,
          displayMode: VideoDisplayMode.liveEventOnly,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('events')
            .doc(widget.eventId)
            .snapshots(),
        builder: (context, eventSnapshot) {
          if (!eventSnapshot.hasData || !eventSnapshot.data!.exists) {
            return const LoadingOverlay();
          }

          final eventData = eventSnapshot.data!.data() as Map<String, dynamic>;
          final eventStatus = eventData['status'] as String?;

          // Check if event is finished - show alert and navigate back
          if (eventStatus == 'finished' && !_hasShownFinishedAlert) {
            _hasShownFinishedAlert = true;
            Future.delayed(const Duration(milliseconds: 100), () {
              if (!mounted) return;
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (dialogContext) => AlertDialog(
                  backgroundColor: Colors.grey[900],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  title: const Text(
                    'Event Finished',
                    style: TextStyle(color: Colors.white),
                  ),
                  content: const Text(
                    'The event has ended.',
                    style: TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(dialogContext); // Close dialog
                        if (mounted) {
                          Navigator.pop(context); // Return to event detail/discover
                        }
                      },
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            });
          }

          // Check permissions asynchronously
          return FutureBuilder<bool>(
            future: _checkAttendeePermission(eventData),
            builder: (ctx, permSnapshot) {
              if (permSnapshot.connectionState == ConnectionState.waiting) {
                return const LoadingOverlay();
              }

              // No permission
              if (!(permSnapshot.data ?? false)) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;

                  final visibility = eventData['visibility'] as String?;
                  final payType = eventData['pay_type'] as String?;
                  final attendeeCount = (eventData['attendee_count'] as int?) ?? 0;

                  // Check if it's a public free event and attendee is over 100th
                  final isPublicFreeEvent = visibility == 'public' && payType == 'Free';
                  final isOver100thAttendee = attendeeCount >= 100;

                  String message = 'You do not have permission to view this event';
                  if (isPublicFreeEvent && isOver100thAttendee) {
                    message = 'This live stream is limited to the first 100 attendees. You are the ${attendeeCount + 1}th attendee.';
                  }

                  Navigator.of(context).pop();
                  showDialog(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      backgroundColor: Colors.grey[900],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      title: const Text(
                        'Cannot Join Live Stream',
                        style: TextStyle(color: Colors.white),
                      ),
                      content: Text(
                        message,
                        style: const TextStyle(color: Colors.grey),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                });
                return const SizedBox.shrink();
              }

              // Has permission - show video stream
              return _buildVideoStream(context);
            },
          );
        },
      ),
    );
  }
}
