import 'package:flutter/material.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class CustomDivider extends StatelessWidget {
  final bool isVertical;

  const CustomDivider({
    super.key,
    this.isVertical = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
        padding: EdgeInsets.symmetric(
            vertical: isVertical ? 0 : 16, horizontal: isVertical ? 16 : 0),
        child: Container(
          width: isVertical ? 1.0 : double.infinity,
          height: isVertical ? double.infinity : 1.0,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: const [
                Colors.transparent,
                Color.fromARGB(50, 0, 0, 0),
                ColorConstants.hint,
                Color.fromARGB(50, 0, 0, 0),
                Colors.transparent,
              ],
              begin: isVertical ? Alignment.topCenter : Alignment.centerLeft,
              end: isVertical ? Alignment.bottomCenter : Alignment.centerRight,
            ),
          ),
        ));
  }
}
