import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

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
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.glassFillLight,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.sm),
              child: images.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: images.first,
                      width: 80,
                      height: 80,
                      memCacheHeight: 160,
                      memCacheWidth: 160,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          Container(width: 80, height: 80, color: AppColors.surface),
                      errorWidget: (_, __, ___) => Container(
                        width: 80,
                        height: 80,
                        color: AppColors.surface,
                        child: const Icon(Icons.storefront_rounded,
                            color: AppColors.textMuted, size: 28),
                      ),
                    )
                  : Container(
                      width: 80,
                      height: 80,
                      color: AppColors.surface,
                      child: const Icon(Icons.storefront_rounded,
                          color: AppColors.textMuted, size: 28),
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.category_rounded,
                          size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        listingType.isNotEmpty
                            ? listingType[0].toUpperCase() +
                                listingType.substring(1)
                            : '',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.attach_money_rounded,
                          size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        '\$${price.toStringAsFixed(0)} ${priceType == 'perPerson' ? '/ person' : '/ event'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (onDelete != null)
              GestureDetector(
                onTap: onDelete,
                child: const Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: AppColors.textMuted,
                ),
              ),
            if (onTap != null && onDelete == null)
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textMuted,
              ),
          ],
        ),
      ),
    );
  }
}
