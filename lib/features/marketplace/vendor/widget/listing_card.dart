import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/design/widgets/glass_card.dart';

class ListingCard extends StatelessWidget {
  final Map<String, dynamic> listing;
  final String listingId;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const ListingCard({
    super.key,
    required this.listing,
    required this.listingId,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final title = listing['title'] ?? '';
    final price = (listing['price'] ?? 0).toDouble();
    final priceType = listing['price_type'] ?? 'perEvent';
    final images = List<String>.from(listing['image_urls'] ?? []);
    final listingType = listing['listing_type'] ?? '';

    return GestureDetector(
      onTap: onTap,
      child: GlassCardLite(
        padding: EdgeInsets.zero,
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppRadii.card),
                bottomLeft: Radius.circular(AppRadii.card),
              ),
              child: images.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: images.first,
                      width: 90,
                      height: 90,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        width: 90,
                        height: 90,
                        color: AppColors.glassFill,
                        child: const Icon(
                          Icons.image_outlined,
                          color: AppColors.textMuted,
                        ),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        width: 90,
                        height: 90,
                        color: AppColors.glassFill,
                        child: const Icon(
                          Icons.broken_image_outlined,
                          color: AppColors.textMuted,
                        ),
                      ),
                    )
                  : Container(
                      width: 90,
                      height: 90,
                      color: AppColors.glassFill,
                      child: const Icon(
                        Icons.image_outlined,
                        color: AppColors.textMuted,
                      ),
                    ),
            ),
            // Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      listingType[0].toUpperCase() +
                          listingType.substring(1),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '\$${price.toStringAsFixed(0)} ${priceType == 'perPerson' ? '/ person' : '/ event'}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Actions
            if (onDelete != null)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: GestureDetector(
                  onTap: onDelete,
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            if (onTap != null && onDelete == null)
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.textMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
