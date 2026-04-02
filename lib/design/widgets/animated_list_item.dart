import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

/// Wraps a child widget with a cartoon-style staggered entrance animation.
///
/// Each item fades in, slides, and scales up with a playful overshoot,
/// staggered by [index] so items appear one by one.
///
/// Set [axis] to [Axis.horizontal] for horizontal lists (slides from right).
class AnimatedListItem extends StatefulWidget {
  final int index;
  final Widget child;
  final Axis axis;

  /// Maximum number of items that get a stagger delay.
  /// Items beyond this index animate immediately with max delay.
  static const int maxStaggerItems = 10;

  const AnimatedListItem({
    super.key,
    required this.index,
    required this.child,
    this.axis = Axis.vertical,
  });

  @override
  State<AnimatedListItem> createState() => _AnimatedListItemState();
}

class _AnimatedListItemState extends State<AnimatedListItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: AppDurations.stagger,
    );

    // Fade: simple ease-in
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );

    // Slide: cartoon pop with overshoot
    final slideCurved = CurvedAnimation(
      parent: _controller,
      curve: AppCurves.popIn,
    );

    final slideOffset = widget.axis == Axis.horizontal
        ? const Offset(0.15, 0.0) // slide from right
        : const Offset(0.0, 0.12); // slide from bottom
    _slideAnimation = Tween<Offset>(
      begin: slideOffset,
      end: Offset.zero,
    ).animate(slideCurved);

    // Scale: slight grow with overshoot
    _scaleAnimation = Tween<double>(
      begin: 0.92,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: AppCurves.popIn,
    ));

    // Stagger delay capped at maxStaggerItems
    final clampedIndex =
        math.min(widget.index, AnimatedListItem.maxStaggerItems);
    final delay = AppDurations.staggerInterval * clampedIndex;

    Future.delayed(delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Helper for lists that don't provide an index in their itemBuilder
/// (e.g. FirestoreListView). Tracks index automatically.
///
/// Usage:
/// ```dart
/// final _anim = ListAnimationTracker();
///
/// Widget build(BuildContext context) {
///   _anim.reset();
///   return FirestoreListView.separated(
///     itemBuilder: (context, snapshot) => _anim.wrap(MyWidget(...)),
///   );
/// }
/// ```
class ListAnimationTracker {
  int _index = 0;
  final Axis axis;

  ListAnimationTracker({this.axis = Axis.vertical});

  void reset() => _index = 0;

  Widget wrap(Widget child) {
    return AnimatedListItem(
      index: _index++,
      axis: axis,
      child: child,
    );
  }
}
