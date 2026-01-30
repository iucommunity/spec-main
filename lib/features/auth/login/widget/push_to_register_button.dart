import 'package:flutter/cupertino.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:go_router/go_router.dart';

class PushToRegisterButton extends StatelessWidget {
  const PushToRegisterButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text('Don’t have an account?', style: TextStyles.s13w400),
        const SizedBox(width: 4),
        CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () {
            context.push('/register');
          },
          child: Text('Sign Up',
              style: TextStyles.s13w400
                  .copyWith(color: ColorConstants.primaryBlue)),
        ),
      ],
    );
  }
}
