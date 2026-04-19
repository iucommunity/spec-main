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
      await FirebaseFirestore.instance
          .collection('events')
          .doc(widget.eventId)
          .collection('active_viewers')
          .doc(uid)
          .set({
            'user_id': uid,
            'joined_at': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      debugPrint('Error adding active viewer: $e');
    }
  }

  Future<void> _removeActiveViewer() async {
    try {
      final uid = AuthService.me!.uid;
      await FirebaseFirestore.instance
          .collection('events')
          .doc(widget.eventId)
          .collection('active_viewers')
          .doc(uid)
          .delete();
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

    // Public paid events: verify ticket purchase
    if (payType != 'Free') {
      try {
        final snap = await FirebaseFirestore.instance
            .collectionGroup('tickets')
            .where('event.id', isEqualTo: widget.eventId)
            .where('user_id', isEqualTo: uid)
            .limit(1)
            .get();
        final hasPaidTicket = snap.docs.isNotEmpty;
        debugPrint('Has Paid Ticket: $hasPaidTicket');
        return hasPaidTicket;
      } catch (e) {
        debugPrint('Error checking ticket: $e');
        return false;
      }
    }

    // Public free events: allowed
    debugPrint('Public Free Event - Allowed');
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
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('You do not have permission to view this event'),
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
