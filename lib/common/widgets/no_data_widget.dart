import 'package:flutter/material.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class NoDataWidget extends StatelessWidget {
  final String text;
  const NoDataWidget({super.key, this.text = "No data"});

  @override
  Widget build(BuildContext context) {
    return Center(
        child: Text(text, textAlign: TextAlign.center, style: TextStyles.text));
  }
}
