import 'package:cached_network_image/cached_network_image.dart';

import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/models/decoration_model.dart';
import 'package:flutter/material.dart';
import 'package:gradient_borders/box_borders/gradient_box_border.dart';

class DecorationItem extends StatelessWidget {
  final GestureTapCallback? onTap;
  final DecorationModel decoration;
  const DecorationItem({super.key, this.onTap, required this.decoration});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: onTap,
        child: Stack(children: [
          Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                  border: const GradientBoxBorder(
                      gradient: LinearGradient(colors: [
                    ColorConstants.primaryBlue,
                    ColorConstants.primaryPurple,
                    Color(0xFF24F3F0),
                  ])),
                  image: DecorationImage(
                      fit: BoxFit.cover,
                      image: CachedNetworkImageProvider(decoration.imageUrls[0])),
                  borderRadius: BorderRadius.circular(12))),
          Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Text(decoration.title, style: TextStyles.h5))
        ]));
  }
}
