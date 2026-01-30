import 'package:flutter/material.dart';
import 'package:spectraven/common/widgets/chatview/chatview.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage(
      {super.key,
      required this.imagePath,
      required this.title,
      required this.description,
      required this.totalPages,
      required this.index,
      required this.onNext,
      required this.onSkip});
  final String imagePath;
  final String title;
  final String description;
  final int totalPages;
  final int index;
  final VoidCallBack onNext;
  final VoidCallBack onSkip;

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      Image.asset(
        imagePath,
        width: double.infinity,
      ),
      Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: EdgeInsets.all(40),
            decoration: BoxDecoration(
              color: ColorConstants.primaryBlue,
              borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(title,
                  textAlign: TextAlign.center,
                  style: TextStyles.h4.copyWith(color: Colors.white)),
              const SizedBox(height: 16),
              Text(description,
                  textAlign: TextAlign.center,
                  style: TextStyles.text
                      .copyWith(color: Colors.white.withValues(alpha: 0.8))),
              const SizedBox(height: 40),
              Row(children: [
                GestureDetector(
                    onTap: onSkip,
                    child: Text(
                      "Skip",
                      style: TextStyles.textBold
                          .copyWith(color: Colors.white.withValues(alpha: 0.5)),
                    )),
                const Spacer(),
                Row(
                    spacing: 8,
                    children: List.generate(
                        totalPages,
                        (index) => Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                                color: Colors.white.withValues(
                                    alpha: index == this.index ? 1 : 0.2),
                                borderRadius: BorderRadius.circular(4))))),
                const Spacer(),
                GestureDetector(
                    onTap: onNext,
                    child: Text(
                      index == totalPages - 1 ? "Start" : "Next",
                      style: TextStyles.textBold.copyWith(color: Colors.white),
                    ))
              ])
            ]),
          ))
    ]);
  }
}
