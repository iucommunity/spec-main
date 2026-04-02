import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:spectraven/design/tokens.dart';

/// Premium event card with image header, gradient scrim overlay,
/// metadata row, and optional CTA button.
class EventCard extends StatefulWidget {
  final String? imageUrl;
  final String title;
  final String? subtitle;
  final String? location;
  final String? date;
  final Widget? trailing;
  final VoidCallback? onTap;
  final double imageHeight;
  final double borderRadius;

  const EventCard({
    super.key,
    this.imageUrl,
    required this.title,
    this.subtitle,
    this.location,
    this.date,
    this.trailing,
    this.onTap,
    this.imageHeight = 180,
    this.borderRadius = AppRadii.card,
  });

  @override
  State<EventCard> createState() => _EventCardState();
}

class _EventCardState extends State<EventCard> {
  final ValueNotifier<bool> _pressed = ValueNotifier(false);

  @override
  void dispose() {
    _pressed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: widget.onTap != null ? (_) => _pressed.value = true : null,
      onTapUp: widget.onTap != null ? (_) => _pressed.value = false : null,
      onTapCancel: () => _pressed.value = false,
      child: ValueListenableBuilder<bool>(
        valueListenable: _pressed,
        builder: (context, pressed, child) => AnimatedScale(
          scale: pressed ? kPressScale : 1.0,
          duration: AppDurations.fast,
          curve: AppCurves.standard,
          child: child!,
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            color: AppColors.glassFillLight,
            border: Border.all(color: AppColors.glassBorder),
            boxShadow: AppEffects.cardShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Image header with scrim
              if (widget.imageUrl != null && widget.imageUrl!.isNotEmpty)
                _buildImageHeader(),
              // Content
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        widget.subtitle!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (widget.date != null || widget.location != null) ...[
                      const SizedBox(height: 10),
                      _buildMetadataRow(),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageHeader() {
    return SizedBox(
      height: widget.imageHeight,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: widget.imageUrl!,
            fit: BoxFit.cover,
            memCacheHeight: (widget.imageHeight * 2).toInt(),
            placeholder: (_, __) => Container(color: AppColors.surface),
            errorWidget: (_, __, ___) => Container(
              color: AppColors.surface,
              child: const Icon(Icons.image_not_supported_outlined,
                  color: AppColors.textMuted, size: 40),
            ),
          ),
          // Scrim overlay for text readability
          Positioned.fill(
            child: DecoratedBox(
              decoration:
                  const BoxDecoration(gradient: AppGradients.imageScrimBottom),
            ),
          ),
          // Date badge
          if (widget.date != null)
            Positioned(
              bottom: 12,
              left: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.glassFill,
                  borderRadius: AppRadii.pillBorder,
                  border: Border.all(color: AppColors.glassBorderSubtle),
                ),
                child: Text(
                  widget.date!,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          if (widget.trailing != null)
            Positioned(
              bottom: 12,
              right: 12,
              child: widget.trailing!,
            ),
        ],
      ),
    );
  }

  Widget _buildMetadataRow() {
    return Row(
      children: [
        if (widget.date != null) ...[
          const Icon(Icons.access_time_rounded,
              size: 14, color: AppColors.primary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              widget.date!,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
        if (widget.date != null && widget.location != null)
          const SizedBox(width: 12),
        if (widget.location != null) ...[
          const Icon(Icons.location_on_outlined,
              size: 14, color: AppColors.primary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              widget.location!,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );
  }
}

/// Compact horizontal event card for lists (thumbnail + details).
class EventCardCompact extends StatelessWidget {
  final String? imageUrl;
  final String title;
  final String? subtitle;
  final String? date;
  final VoidCallback? onTap;

  const EventCardCompact({
    super.key,
    this.imageUrl,
    required this.title,
    this.subtitle,
    this.date,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.glassFillLight,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.sm),
              child: SizedBox(
                width: 72,
                height: 72,
                child: imageUrl != null && imageUrl!.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: imageUrl!,
                        fit: BoxFit.cover,
                        memCacheHeight: 144,
                        memCacheWidth: 144,
                        placeholder: (_, __) =>
                            Container(color: AppColors.surface),
                        errorWidget: (_, __, ___) =>
                            Container(color: AppColors.surface),
                      )
                    : Container(
                        color: AppColors.surface,
                        child: const Icon(Icons.event,
                            color: AppColors.textMuted, size: 28),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (date != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      date!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textMuted, size: 20),
          ],
        ),
      ),
    );
  }
}
