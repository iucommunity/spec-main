import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/widgets/attendees_bottom_sheet.dart';
import 'package:spectraven/common/widgets/avatar_widget.dart';
import 'package:spectraven/design/tokens.dart';

class EventAttendeesWidget extends StatefulWidget {
  final String eventId;
  final bool showViewAll;
  final double avatarRadius;

  const EventAttendeesWidget({
    super.key,
    required this.eventId,
    this.showViewAll = false,
    this.avatarRadius = 14,
  });

  @override
  State<EventAttendeesWidget> createState() => _EventAttendeesWidgetState();
}

class _EventAttendeesWidgetState extends State<EventAttendeesWidget> {
  int _totalCount = 0;
  List<_AttendeeInfo> _attendees = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _fetchAttendees();
  }

  Future<void> _fetchAttendees() async {
    try {
      final countFuture = FirebaseFirestore.instance
          .collectionGroup('tickets')
          .where('event.id', isEqualTo: widget.eventId)
          .aggregate(sum('quantity'))
          .get();

      final docsFuture = FirebaseFirestore.instance
          .collectionGroup('tickets')
          .where('event.id', isEqualTo: widget.eventId)
          .limit(4)
          .get();

      final results = await Future.wait([countFuture, docsFuture]);
      final countResult = results[0] as AggregateQuerySnapshot;
      final docsResult = results[1] as QuerySnapshot;

      final total = countResult.getSum('quantity')?.toInt() ?? 0;

      if (total == 0 || !mounted) {
        if (mounted) setState(() => _loaded = true);
        return;
      }

      // Get unique user_ids from ticket docs
      final userIds = <String>{};
      for (final doc in docsResult.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final userId = data['user_id'] as String?;
        if (userId != null) userIds.add(userId);
      }

      // Fetch user docs for avatars
      final attendees = <_AttendeeInfo>[];
      for (final userId in userIds.take(4)) {
        try {
          final userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .get();
          if (userDoc.exists) {
            final data = userDoc.data()!;
            attendees.add(_AttendeeInfo(
              avatarUrl: data['avatar_url'] ?? '',
              firstName: data['first_name'] ?? '',
            ));
          }
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _totalCount = total;
        _attendees = attendees;
        _loaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _totalCount == 0) return const SizedBox.shrink();

    return Row(
      children: [
        // Overlapping avatars
        if (_attendees.isNotEmpty)
          SizedBox(
            width: _avatarRowWidth,
            height: widget.avatarRadius * 2,
            child: Stack(
              children: List.generate(_attendees.length, (index) {
                final offset = index * widget.avatarRadius * 1.3;
                return Positioned(
                  left: offset,
                  child: AvatarWidget(
                    avatarUrl: _attendees[index].avatarUrl,
                    name: _attendees[index].firstName,
                    radius: widget.avatarRadius,
                  ),
                );
              }),
            ),
          ),
        if (_attendees.isNotEmpty) const SizedBox(width: 8),
        // Count text
        Expanded(
          child: Text(
            '$_totalCount attending',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        // View All button
        if (widget.showViewAll)
          GestureDetector(
            onTap: () => _showAttendeesSheet(context),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'View All',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(width: 4),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
      ],
    );
  }

  double get _avatarRowWidth {
    if (_attendees.isEmpty) return 0;
    final count = _attendees.length;
    return (count - 1) * widget.avatarRadius * 1.3 + widget.avatarRadius * 2;
  }

  void _showAttendeesSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      builder: (_) => AttendeesBottomSheet(eventId: widget.eventId),
    );
  }
}

class _AttendeeInfo {
  final String avatarUrl;
  final String firstName;

  _AttendeeInfo({required this.avatarUrl, required this.firstName});
}
