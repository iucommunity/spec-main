import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/design/tokens.dart';

class AttendeesBottomSheet extends StatefulWidget {
  final String eventId;

  const AttendeesBottomSheet({super.key, required this.eventId});

  @override
  State<AttendeesBottomSheet> createState() => _AttendeesBottomSheetState();
}

class _AttendeesBottomSheetState extends State<AttendeesBottomSheet> {
  List<_AttendeeUser> _attendees = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchAttendees();
  }

  Future<void> _fetchAttendees() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collectionGroup('tickets')
          .where('event.id', isEqualTo: widget.eventId)
          .get();

      // Deduplicate by user_id
      final userIds = <String>{};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final userId = data['user_id'] as String?;
        if (userId != null) userIds.add(userId);
      }

      // Fetch user docs
      final attendees = <_AttendeeUser>[];
      for (final userId in userIds) {
        try {
          final userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .get();
          if (userDoc.exists) {
            final data = userDoc.data()!;
            attendees.add(_AttendeeUser(
              id: userId,
              firstName: data['first_name'] ?? '',
              lastName: data['last_name'] ?? '',
              avatarUrl: data['avatar_url'] ?? '',
            ));
          }
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _attendees = attendees;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.85,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            // Handle bar
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textMuted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            // Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Row(
                children: [
                  const Text(
                    'Attendees',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!_loading)
                    Text(
                      '(${_attendees.length})',
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            const Divider(color: AppColors.divider, height: 1),
            // List
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : _attendees.isEmpty
                      ? const Center(
                          child: Text(
                            'No attendees yet',
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                          itemCount: _attendees.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 4),
                          itemBuilder: (context, index) {
                            final attendee = _attendees[index];
                            return _buildAttendeeItem(attendee);
                          },
                        ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAttendeeItem(_AttendeeUser attendee) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        context.push('/browse_profile/${attendee.id}');
      },
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            AvatarWidget(
              avatarUrl: attendee.avatarUrl,
              name: attendee.firstName,
              radius: 22,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                '${attendee.firstName} ${attendee.lastName}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 20,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _AttendeeUser {
  final String id;
  final String firstName;
  final String lastName;
  final String avatarUrl;

  _AttendeeUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.avatarUrl,
  });
}
