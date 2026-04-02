import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

/// Generates programmatic map marker icons.
class MapMarkerHelper {
  MapMarkerHelper._();

  static const _markerSize = 40.0;
  static const _pinColor = Color(0xFF4A7DFF);

  /// Blue-filled location pin (for selected markers).
  static Future<BitmapDescriptor> filledPin() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    _drawPin(canvas, filled: true);
    return _toBitmap(recorder);
  }

  /// Blue-border-only location pin (for unselected markers).
  static Future<BitmapDescriptor> outlinePin() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    _drawPin(canvas, filled: false);
    return _toBitmap(recorder);
  }

  /// Circular marker with a network image inside (for service maps).
  /// Falls back to outline pin if image fails to load.
  static Future<BitmapDescriptor> imagePin(String imageUrl,
      {bool selected = false}) async {
    try {
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode != 200) return outlinePin();

      final codec = await ui.instantiateImageCodec(
        response.bodyBytes,
        targetWidth: 100,
        targetHeight: 100,
      );
      final frame = await codec.getNextFrame();
      final image = frame.image;

      const size = 48.0;
      const totalHeight = size + 12.0; // circle + pin tail
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      final center = Offset(size / 2, size / 2);
      final radius = size / 2;

      // Draw pin tail
      final tailPaint = Paint()
        ..color = selected ? _pinColor : _pinColor.withValues(alpha: 0.7);
      final tailPath = Path()
        ..moveTo(center.dx - 6, center.dy + radius - 4)
        ..lineTo(center.dx, totalHeight)
        ..lineTo(center.dx + 6, center.dy + radius - 4)
        ..close();
      canvas.drawPath(tailPath, tailPaint);

      // Border circle
      final borderPaint = Paint()
        ..color = selected ? _pinColor : _pinColor.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 3.5 : 2.5;
      canvas.drawCircle(center, radius - 2, borderPaint);

      // Clip and draw image
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: radius - 3)));
      final src = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
      final dst = Rect.fromCircle(center: center, radius: radius - 3);
      canvas.drawImageRect(image, src, dst, Paint());
      canvas.restore();

      final picture = recorder.endRecording();
      final img = await picture.toImage(size.toInt(), totalHeight.toInt());
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      return BitmapDescriptor.bytes(byteData!.buffer.asUint8List());
    } catch (_) {
      return selected ? filledPin() : outlinePin();
    }
  }

  /// Large blue-pink gradient pin with user's profile image (2x size).
  /// Used to show user's current location on map.
  static Future<BitmapDescriptor> userLocationPin(String? imageUrl) async {
    const size = 80.0; // 2x the normal imagePin size (48)
    const totalHeight = size + 16.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final center = Offset(size / 2, size / 2);
    final radius = size / 2;

    // Blue-pink gradient colors
    const blueColor = Color(0xFF4A7DFF);
    const pinkColor = Color(0xFFFF1DA5);

    // Draw pin tail with gradient
    final tailPath = Path()
      ..moveTo(center.dx - 8, center.dy + radius - 6)
      ..lineTo(center.dx, totalHeight)
      ..lineTo(center.dx + 8, center.dy + radius - 6)
      ..close();
    final tailPaint = Paint()
      ..shader = const LinearGradient(
        colors: [blueColor, pinkColor],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(center.dx - 8, center.dy, 16, totalHeight - center.dy));
    canvas.drawPath(tailPath, tailPaint);

    // Draw gradient border circle
    final borderRect = Rect.fromCircle(center: center, radius: radius - 2);
    final borderPaint = Paint()
      ..shader = const LinearGradient(
        colors: [blueColor, pinkColor],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(borderRect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;
    canvas.drawCircle(center, radius - 2, borderPaint);

    // White background circle
    canvas.drawCircle(center, radius - 5, Paint()..color = Colors.white);

    // Try to draw user image
    ui.Image? userImage;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      try {
        final response = await http.get(Uri.parse(imageUrl));
        if (response.statusCode == 200) {
          final codec = await ui.instantiateImageCodec(
            response.bodyBytes,
            targetWidth: 160,
            targetHeight: 160,
          );
          final frame = await codec.getNextFrame();
          userImage = frame.image;
        }
      } catch (_) {}
    }

    if (userImage != null) {
      canvas.save();
      canvas.clipPath(
          Path()..addOval(Rect.fromCircle(center: center, radius: radius - 6)));
      final src = Rect.fromLTWH(
          0, 0, userImage.width.toDouble(), userImage.height.toDouble());
      final dst = Rect.fromCircle(center: center, radius: radius - 6);
      canvas.drawImageRect(userImage, src, dst, Paint());
      canvas.restore();
    } else {
      // Fallback: person icon circle
      final iconPaint = Paint()
        ..shader = const LinearGradient(
          colors: [blueColor, pinkColor],
        ).createShader(Rect.fromCircle(center: center, radius: radius - 6));
      canvas.drawCircle(center, radius - 6, iconPaint);
      // Simple person silhouette
      canvas.drawCircle(
          Offset(center.dx, center.dy - 6), 8, Paint()..color = Colors.white);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(center.dx - 12, center.dy + 4, 24, 16),
          const Radius.circular(8),
        ),
        Paint()..color = Colors.white,
      );
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), totalHeight.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(byteData!.buffer.asUint8List());
  }

  static void _drawPin(Canvas canvas, {required bool filled}) {
    const w = _markerSize;
    const h = _markerSize + 10; // extra for pin tail
    final center = Offset(w / 2, w / 2);
    final radius = w / 2 - 2;

    // Pin tail
    final tailPaint = Paint()
      ..color = filled ? _pinColor : _pinColor.withValues(alpha: 0.7);
    final tailPath = Path()
      ..moveTo(center.dx - 5, center.dy + radius - 3)
      ..lineTo(center.dx, h)
      ..lineTo(center.dx + 5, center.dy + radius - 3)
      ..close();
    canvas.drawPath(tailPath, tailPaint);

    if (filled) {
      // Filled circle
      canvas.drawCircle(center, radius, Paint()..color = _pinColor);
      // White inner dot
      canvas.drawCircle(center, 5, Paint()..color = Colors.white);
    } else {
      // Border only
      final borderPaint = Paint()
        ..color = _pinColor.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      canvas.drawCircle(center, radius, borderPaint);
      // Small filled dot in center
      canvas.drawCircle(center, 4, Paint()..color = _pinColor.withValues(alpha: 0.5));
    }
  }

  static Future<BitmapDescriptor> _toBitmap(ui.PictureRecorder recorder) async {
    const w = _markerSize;
    const h = _markerSize + 10;
    final picture = recorder.endRecording();
    final image = await picture.toImage(w.toInt(), h.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(byteData!.buffer.asUint8List());
  }
}
