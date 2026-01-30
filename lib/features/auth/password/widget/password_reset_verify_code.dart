import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:pinput/pinput.dart';
part 'password_reset_verify_code_mixin.dart';

class PasswordResetVerifyCode extends StatefulWidget {
  final String email;
  final TextEditingController pinController;
  final PinTheme pinTheme;
  const PasswordResetVerifyCode(
      {super.key,
      required this.email,
      required this.pinController,
      required this.pinTheme});

  @override
  _VerifyCodeState createState() => _VerifyCodeState();
}

class _VerifyCodeState extends State<PasswordResetVerifyCode>
    with PasswordResetVerifyViewMixin {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            children: [
              Text(
                'We\'ve sent a verification code to ${widget.email}',
                textAlign: TextAlign.center,
                style: TextStyles.s13w400,
              ),
              const SizedBox(height: 48),
              Material(
                  child: Pinput(
                controller: widget.pinController,
                defaultPinTheme: defaultPinTheme,
                separatorBuilder: (index) => const SizedBox(width: 8),
                hapticFeedbackType: HapticFeedbackType.lightImpact,
                onCompleted: (pin) {
                  debugPrint('onCompleted: $pin');
                },
                onChanged: (value) {
                  debugPrint('onChanged: $value');
                },
                cursor: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(bottom: 9),
                      width: 22,
                      height: 1,
                      color: ColorConstants.hint,
                    ),
                  ],
                ),
                focusedPinTheme: defaultPinTheme.copyWith(
                  decoration: defaultPinTheme.decoration!.copyWith(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: ColorConstants.primaryBlue, width: 1.5),
                  ),
                ),
                submittedPinTheme: defaultPinTheme.copyWith(
                  decoration: defaultPinTheme.decoration!.copyWith(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: ColorConstants.primaryBlue, width: 1.5),
                  ),
                ),
                errorPinTheme: defaultPinTheme.copyBorderWith(
                  border: Border.all(color: Colors.redAccent),
                ),
              )),
              const SizedBox(height: 48),
              Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                      onTap: onResend,
                      child: const Text(
                        'Resend',
                        style: TextStyle(color: ColorConstants.primaryBlue),
                      ))),
            ],
          ),
        ),
        const SizedBox(height: 80),
      ],
    );
  }
}
