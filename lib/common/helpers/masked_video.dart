import 'dart:async';
import 'package:flutter/material.dart';
import 'dart:ui' as ui;


class MaskedVideo extends StatelessWidget {
  final ImageProvider image;
  final Widget child;
  const MaskedVideo({super.key, required this.image, required this.child});
  @override
  Widget build(BuildContext context) => FutureBuilder<ui.Image>(
      future: loadImage(),
      builder: (context, snap) => snap.hasData
          ? ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) {
                final imageSize = Size(
                    snap.data!.width.toDouble(), snap.data!.height.toDouble());
                final fitSize =
                    applyBoxFit(BoxFit.cover, imageSize, bounds.size);
                final scaleWidth = fitSize.destination.width / imageSize.width;
                final scaleHeight =
                    fitSize.destination.height / imageSize.height;
                final matrix = Matrix4.identity()
                  ..scale(scaleWidth, scaleHeight)
                  ..translate(
                    -(bounds.size.width - fitSize.destination.width) / 2,
                    -(bounds.size.height - fitSize.destination.height) / 2,
                  );
                return ImageShader(
                    snap.data!, TileMode.clamp, TileMode.clamp, matrix.storage);
              },
              child: child)
          : Container());

  Future<ui.Image> loadImage() async {
    final completer = Completer<ui.Image>();
    final stream = image.resolve(ImageConfiguration());
    stream.addListener(
        ImageStreamListener((info, _) => completer.complete(info.image)));
    return completer.future;
  }
}
