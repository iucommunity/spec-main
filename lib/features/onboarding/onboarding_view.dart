import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/design/tokens.dart';
import 'package:spectraven/features/onboarding/widgets/onboarding_page.dart';

part 'onboarding_view_mixin.dart';

class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView>
    with OnboardingViewMixin {
  final PageController _controller = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goToLogin() => context.go('/login');

  void _onNext() {
    if (_currentPage == _slides.length - 1) {
      _goToLogin();
    } else {
      _controller.nextPage(
        duration: AppDurations.slow,
        curve: AppCurves.standard,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDeep,
      body: PageView.builder(
        controller: _controller,
        physics: const NeverScrollableScrollPhysics(),
        onPageChanged: (index) => setState(() => _currentPage = index),
        itemCount: _slides.length,
        itemBuilder: (context, index) => OnboardingPage(
          imagePath: _slides[index]['image']!,
          title: _slides[index]['title']!,
          description: _slides[index]['description']!,
          totalPages: _slides.length,
          index: index,
          onNext: _onNext,
          onSkip: _goToLogin,
        ),
      ),
    );
  }
}
