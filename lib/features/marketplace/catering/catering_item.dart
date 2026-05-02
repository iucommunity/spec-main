import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/core/models/catering_model.dart';
import 'package:flutter/material.dart';

class CateringItem extends StatelessWidget {
  final GestureTapCallback? onTap;
  final CateringModel catering;
  const CateringItem({super.key, this.onTap, required this.catering});

  String? get _imageUrl =>
      catering.imageUrls.isNotEmpty && catering.imageUrls[0].isNotEmpty
          ? catering.imageUrls[0]
          : null;

  /// One entry per pricing model. 'both' returns two lines so neither
  /// price gets dropped on the marketplace card.
  List<String> get _priceLines {
    final fmt = NumberFormat.simpleCurrency(name: 'USD');
    if (catering.priceType == 'both') {
      return [
        if (catering.pricePerPerson != null)
          'From ${fmt.format(catering.pricePerPerson)} / person',
        if (catering.pricePerEvent != null)
          'From ${fmt.format(catering.pricePerEvent)} / event',
      ];
    }
    if (catering.priceType == 'perPerson' &&
        catering.pricePerPerson != null) {
      return ['From ${fmt.format(catering.pricePerPerson)} / person'];
    }
    if (catering.pricePerEvent != null) {
      return ['From ${fmt.format(catering.pricePerEvent)} / event'];
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: onTap,
        child: Stack(children: [
          Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                  border: Border.all(color: AppColors.glassBorder),
                  color: AppColors.surface,
                  image: _imageUrl != null
                      ? DecorationImage(
                          fit: BoxFit.cover,
                          image: CachedNetworkImageProvider(_imageUrl!))
                      : null,
                  borderRadius: BorderRadius.circular(AppRadii.md))),
          Positioned.fill(
              child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    gradient: AppGradients.imageScrim,
                  ))),
          Positioned(
              left: 16,
              right: 16,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(catering.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      )),
                  if (catering.fullAddress.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(catering.fullAddress,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.7),
                        )),
                  ],
                  // One Text per price line so 'both' listings show both
                  // prices stacked vertically.
                  for (final line in _priceLines) ...[
                    const SizedBox(height: 3),
                    Text(line,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.85),
                        )),
                  ],
                ],
              )),
          if (catering.averageRating > 0)
            Positioned(
                top: 12,
                right: 12,
                child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.star_rounded,
                          color: Color(0xFFFFB800), size: 18),
                      const SizedBox(width: 4),
                      Text(catering.averageRating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          )),
                      const SizedBox(width: 3),
                      Text('(${catering.reviewAmount})',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.7),
                          )),
                    ]))),
        ]));
  }
}
