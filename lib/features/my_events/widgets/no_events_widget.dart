import 'package:flutter/widgets.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class NoEventsWidget extends StatelessWidget {
  const NoEventsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
            spacing: 20,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
          Image.asset('assets/images/calendar.png'),
          Text("No Events", style: TextStyles.h4)
        ]);
  }
}
