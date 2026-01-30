import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:flutter/material.dart';

class EventGuestWidget extends StatefulWidget {
  final EventModel event;
  final bool forDashboard;

  const EventGuestWidget({
    required this.event,
    this.forDashboard = false,
    super.key,
  });

  @override
  EventGuestWidgetState createState() => EventGuestWidgetState();
}

class EventGuestWidgetState extends State<EventGuestWidget> {
  bool isLoading = true;
  bool editable = false;

  int totalInvites = 0;
  int acceptedCount = 0;
  int declinedCount = 0;
  int pendingCount = 0;

  @override
  void initState() {
    super.initState();
    editable = widget.event.userId == AuthService.me!.uid &&
        widget.event.status == 'editable';
    loadInvitationCounts();
  }

  Future<void> loadInvitationCounts() async {
    final invitationsRef = FirebaseFirestore.instance
        .collection('events')
        .doc(widget.event.id)
        .collection('invitations');

    try {
      // Run count queries in parallel
      final results = await Future.wait([
        invitationsRef.count().get(),
        invitationsRef
            .where('attending_status', isEqualTo: 'Attending')
            .count()
            .get(),
        invitationsRef
            .where('attending_status', isEqualTo: 'Not Attending')
            .count()
            .get(),
        invitationsRef
            .where('attending_status', isEqualTo: 'Pending')
            .count()
            .get(),
      ]);

      if (!mounted) return;

      setState(() {
        totalInvites = results[0].count ?? 0;
        acceptedCount = results[1].count ?? 0;
        declinedCount = results[2].count ?? 0;
        pendingCount = results[3].count ?? 0;
        isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Card.outlined(
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title row with optional "Manage" button
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Invitations",
                    style: TextStyles.h5,
                  ),
                ),
                if (editable)
                  GestureDetector(
                      onTap: onManageGuests,
                      child: Row(children: [
                        Text("Manage",
                            style: TextStyles.textSmall
                                .copyWith(color: ColorConstants.primaryBlue)),
                        Icon(Icons.arrow_circle_right_outlined)
                      ]))
              ],
            ),
            const SizedBox(height: 16),
            // Invitation stats
            _buildStatRow("Total Invites", totalInvites),
            const SizedBox(height: 4),
            _buildStatRow("Attending", acceptedCount),
            _buildStatRow("Not Attending", declinedCount),
            _buildStatRow("Pending", pendingCount),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, int count) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyles.text.copyWith(color: ColorConstants.neutral2),
          ),
        ),
        Text(
          count.toString(),
          style: TextStyles.h4.copyWith(color: ColorConstants.primaryBlue),
        ),
      ],
    );
  }

  onManageGuests() async {
    await context.push('/my_events/invitations/${widget.event.id}');
    loadInvitationCounts(); // refresh after return
  }
}
