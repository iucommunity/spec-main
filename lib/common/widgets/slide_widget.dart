import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:preload_page_view/preload_page_view.dart';
import 'package:spectraven/design/tokens.dart';

class SlideWidget extends StatefulWidget {
  final List<String> imageUrls;
  const SlideWidget({super.key, required this.imageUrls});

  @override
  _SlideWidgetState createState() => _SlideWidgetState();
}

class _SlideWidgetState extends State<SlideWidget>
    with SingleTickerProviderStateMixin {
  final PreloadPageController _pageController = PreloadPageController();
  late Timer _timer;
  late AnimationController _glassController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _glassController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(period: const Duration(milliseconds: 4000));
    _startAutoSlide();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _timer.cancel();
    _glassController.dispose();
    super.dispose();
  }

  void _startAutoSlide() {
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_currentPage < widget.imageUrls.length - 1) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }
      _pageController.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
      );
    });
  }

  Widget _buildImage(String imageUrl) {
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      placeholder: (context, url) => const Center(
        child: CircularProgressIndicator(),
      ),
      errorWidget: (context, url, error) => const Icon(Icons.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: Stack(children: [
        SizedBox(
          height: 250,
          child: PreloadPageView(
              controller: _pageController,
              preloadPagesCount: widget.imageUrls.length,
              onPageChanged: (int page) {
                setState(() {
                  _currentPage = page;
                });
              },
              children:
                  widget.imageUrls.map((url) => _buildImage(url)).toList()),
        ),
        // Diagonal glass shimmer effect
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _glassController,
            builder: (context, _) {
              final value = _glassController.value;
              // Translate from -1.5 to 1.5 so the band fully enters and exits
              final offset = -1.5 + value * 3.0;
              return ShaderMask(
                shaderCallback: (bounds) {
                  return LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.transparent,
                      Colors.white.withValues(alpha: 0.08),
                      Colors.white.withValues(alpha: 0.18),
                      Colors.white.withValues(alpha: 0.08),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
                    transform: _SlideGradientTransform(offset),
                  ).createShader(bounds);
                },
                blendMode: BlendMode.srcATop,
                child: Container(color: Colors.white),
              );
            },
          ),
        ),
        if (widget.imageUrls.length > 1)
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.imageUrls.length, (i) {
                final isActive = i == _currentPage;
                return AnimatedContainer(
                  duration: AppDurations.fast,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: isActive ? 20 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    color: isActive
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.4),
                  ),
                );
              }),
            ),
          ),
      ]),
    );
  }
}

class _SlideGradientTransform extends GradientTransform {
  final double offset;
  const _SlideGradientTransform(this.offset);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    // Translate the gradient diagonally based on the offset
    return Matrix4.translationValues(
      bounds.width * offset,
      bounds.height * offset * 0.5,
      0,
    );
  }
}
