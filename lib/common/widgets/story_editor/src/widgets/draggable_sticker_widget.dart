import 'package:spectraven/common/widgets/story_editor/src/utils/matrix_gesture_detector.dart';
import 'package:flutter/material.dart';

class DraggableStickerWidget extends StatefulWidget {
  final String stickerPath;
  const DraggableStickerWidget({super.key, required this.stickerPath});

  @override
  State<DraggableStickerWidget> createState() => _DraggableStickerWidgetState();
}

class _DraggableStickerWidgetState extends State<DraggableStickerWidget> {
  Offset offset = const Offset(0, 0);
  final ValueNotifier<Matrix4> notifier = ValueNotifier(Matrix4.identity());

  @override
  Widget build(BuildContext context) {
    return MatrixGestureDetector(
      onMatrixUpdate: (m, tm, sm, rm) {
        notifier.value = m;
      },
      child: AnimatedBuilder(
        animation: notifier,
        builder: (BuildContext context, Widget? child) {
          return Transform(
            transform: notifier.value,
            child: Align(
                alignment: Alignment.center,
                child: Image.asset(widget.stickerPath)),
          );
        },
      ),
    );
  }
}
