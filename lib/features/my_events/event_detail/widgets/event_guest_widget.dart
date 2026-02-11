import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/design/tokens.dart';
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
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.glassBorder),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Invitations',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (editable)
                GestureDetector(
                  onTap: onManageGuests,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: AppRadii.pillBorder,
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Manage',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primary,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_rounded,
                          color: AppColors.primary,
                          size: 14,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              _buildStatPill(
                totalInvites.toString(),
                'Total',
                AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              _buildStatPill(
                acceptedCount.toString(),
                'Attending',
                AppColors.success,
              ),
              const SizedBox(width: AppSpacing.sm),
              _buildStatPill(
                pendingCount.toString(),
                'Pending',
                AppColors.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatPill(String count, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: Border.all(color: color.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            Text(
              count,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  onManageGuests() async {
    await context.push('/my_events/invitations/${widget.event.id}');
    loadInvitationCounts(); // refresh after return
  }
}
