part of "onboarding_view.dart";

mixin OnboardingViewMixin on State<OnboardingView> {
  final List<Map<String, String>> _slides = [
    {
      'image': 'assets/images/onboarding1.png',
      'title': 'Organize Events',
      'description':
          'Easily create and schedule events, then invite your friends to join.',
    },
    {
      'image': 'assets/images/onboarding2.png',
      'title': 'Manage Events',
      'description':
          'Stay on top of tasks, manage your guest list, and keep your budget in check.',
    },
    {
      'image': 'assets/images/onboarding3.png',
      'title': 'Attend Events',
      'description': 'RSVP, view event details, and stay updated on the go.',
    },
  ];
}
