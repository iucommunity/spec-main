import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/new/datetime_range.dart';
import 'package:spectraven/common/widgets/event_attendees_widget.dart';
import 'package:spectraven/core/models/event_model.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/video_feed/attached_videos.dart';

class DiscoverEventItem extends StatefulWidget {
  final EventModel event;
  const DiscoverEventItem({super.key, required this.event});

  @override
  State<DiscoverEventItem> createState() => _DiscoverEventItemState();
}

class _DiscoverEventItemState extends State<DiscoverEventItem> {
  bool _hasVideo = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _checkAttachedVideos();
  }

  void _checkAttachedVideos() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('videos')
          .where('event_id', isEqualTo: widget.event.id)
          .where(Filter.or(
            Filter('who_can_see', isEqualTo: 'everyone'),
            Filter('user.id', isEqualTo: AuthService.me!.uid),
            Filter('allowed_users', arrayContains: AuthService.me!.uid),
          ))
          .limit(1)
          .get();
      if (mounted) {
        setState(() {
          _hasVideo = snapshot.docs.isNotEmpty;
          _loaded = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  String getFormattedDate(DateTime datetime) {
    return DateFormat('E, d MMM yyyy').format(datetime);
  }

  String getFormattedTimeRange(DateTime start, DateTime end) {
    return '${DateFormat('HH:mm').format(start)} - ${DateFormat('HH:mm').format(end)}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.glassFillLight,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.glassBorder),
        boxShadow: AppEffects.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image with date badge
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppRadii.lg),
                  topRight: Radius.circular(AppRadii.lg),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: CachedNetworkImage(
                    imageUrl: widget.event.imageUrls.isEmpty
                        ? ''
                        : widget.event.imageUrls[0],
                    height: 220,
                    fit: BoxFit.cover,
                    placeholder: (_, __) =>
                        Container(height: 220, color: AppColors.surface),
                    errorWidget: (_, __, ___) => Container(
                      height: 220,
                      color: AppColors.surface,
                      child: const Icon(Icons.image_not_supported_outlined,
                          color: AppColors.textMuted, size: 40),
                    ),
                  ),
                ),
              ),
              // Scrim
              Positioned.fill(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: AppGradients.imageScrimBottom,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(AppRadii.lg),
                      topRight: Radius.circular(AppRadii.lg),
                    ),
                  ),
                ),
              ),
              // Date badge
              Positioned(
                bottom: 12,
                right: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                  decoration: BoxDecoration(
                    color: AppColors.glassFill,
                    borderRadius: BorderRadius.circular(AppRadii.xs),
                    border: Border.all(color: AppColors.glassBorderSubtle),
                  ),
                  child: Column(
                    children: [
                      Text(
                        widget.event.start.day.toString(),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 28,
                          height: 1,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      ShaderMask(
                        shaderCallback: (bounds) =>
                            AppGradients.primary.createShader(bounds),
                        child: Text(
                          DateFormat('MMM')
                              .format(widget.event.start)
                              .toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            height: 1,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Content
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.event.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                // DateTime
                Row(
                  children: [
                    const Icon(IconlyLight.calendar,
                        size: 15, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        formatDateTimeRange(
                            widget.event.start, widget.event.end),
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Venue
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(IconlyLight.location,
                        size: 15, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.event.venueTitle ?? 'Not Set',
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textSecondary),
                          ),
                          if (widget.event.fullAddress != null)
                            Text(
                              widget.event.fullAddress!,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textMuted),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                EventAttendeesWidget(
                    eventId: widget.event.id,
                    attendeeCount: widget.event.attendeeCount,
                    recentAttendees: widget.event.recentAttendees,
                    avatarRadius: 12),
                const SizedBox(height: 10),
                // Attached video row
                if (_loaded) _buildVideoRow(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoRow() {
    if (_hasVideo) {
      return Align(
        alignment: Alignment.centerRight,
        child: GestureDetector(
          onTap: () {
            Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => AttachedVideos(eventId: widget.event.id),
            ));
          },
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 18,
              ),
              SizedBox(width: 6),
              Text(
                'Attached Video',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      return const Align(
        alignment: Alignment.centerRight,
        child: Text(
          'No video attached',
          style: TextStyle(
            fontSize: 16,
            color: AppColors.textSecondary,
          ),
        ),
      );
    }
  }
}
