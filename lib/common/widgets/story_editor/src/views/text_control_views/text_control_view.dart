import 'package:spectraven/common/widgets/story_editor/src/controller/controller.dart';
import 'package:flutter/material.dart';

import 'text_top_view.dart';

class TextControlView extends StatelessWidget {
  final FlutterStoryEditorController controller;
  final IconData? icon;
  const TextControlView({super.key, required this.controller, this.icon});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Align(
          alignment: Alignment.topCenter,
          child: TextTopView(
            icon: icon,
            controller: controller,
          ),
        ),
      ],
    );
  }
}
