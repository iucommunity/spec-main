import 'package:cached_network_image/cached_network_image.dart';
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
              bottom: 16,
              child: Text(catering.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  )))
        ]));
  }
}
