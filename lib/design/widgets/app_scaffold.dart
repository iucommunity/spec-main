import 'package:flutter/material.dart';
import 'package:spectraven/design/tokens.dart';

/// A scaffold wrapper that paints the dark gradient background
/// and applies SafeArea handling.
///
/// Use this instead of bare [Scaffold] across the app.
class AppGradientBackground extends StatelessWidget {
  final Widget child;

  /// Whether to apply SafeArea. Defaults to true.
  final bool useSafeArea;

  const AppGradientBackground({
    super.key,
    required this.child,
    this.useSafeArea = true,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = child;
    if (useSafeArea) {
      content = SafeArea(child: content);
    }
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppGradients.background),
      child: content,
    );
  }
}

/// Full scaffold with gradient background, optional app bar slot, and body.
class AppScaffold extends StatelessWidget {
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final Widget? bottomNavigationBar;
  final bool useSafeArea;
  final bool extendBodyBehindAppBar;

  const AppScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.bottomNavigationBar,
    this.useSafeArea = false,
    this.extendBodyBehindAppBar = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppGradients.background),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: extendBodyBehindAppBar,
        appBar: appBar,
        body: useSafeArea ? SafeArea(child: body) : body,
        floatingActionButton: floatingActionButton,
        floatingActionButtonLocation: floatingActionButtonLocation,
        bottomNavigationBar: bottomNavigationBar,
      ),
    );
  }
}
