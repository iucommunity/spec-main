import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spectraven/features/onboarding/widgets/onboarding_page.dart';
part 'onboarding_view_mixin.dart';

class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView>
    with OnboardingViewMixin {
  PageController controller = PageController();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView.builder(
        controller: controller,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) => OnboardingPage(
            imagePath: _slides[index]['image']!,
            title: _slides[index]['title']!,
            description: _slides[index]['description']!,
            totalPages: _slides.length,
            index: index,
            onNext: () {
              if (index == _slides.length - 1) {
                context.go('/login');
              } else {
                controller.nextPage(
                    duration: const Duration(milliseconds: 100),
                    curve: Curves.linear);
              }
            },
            onSkip: () {
              context.go('/login');
            }),
        itemCount: _slides.length,
      ),
    );
  }
}
