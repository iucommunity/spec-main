import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:go_router/go_router.dart';
import 'package:pinput/pinput.dart';
part 'verify_mixin.dart';

class VerifyView extends StatefulWidget {
  final String userId;
  final String email;
  const VerifyView({required this.userId, required this.email, super.key});
  @override
  State<VerifyView> createState() => _VerifyView();
}

class _VerifyView extends State<VerifyView> with VerifyViewMixin {
  @override
  Widget build(context) {
    return GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: CupertinoPageScaffold(
            navigationBar: CupertinoNavigationBar(
              middle: Text(
                "Verification",
              ),
            ),
            child: SafeArea(
                child: Center(
                    child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(children: [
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
                                  controller: pinController,
                                  focusNode: focusNode,
                                  defaultPinTheme: defaultPinTheme,
                                  separatorBuilder: (index) =>
                                      const SizedBox(width: 8),
                                  hapticFeedbackType:
                                      HapticFeedbackType.lightImpact,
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
                                        margin:
                                            const EdgeInsets.only(bottom: 9),
                                        width: 22,
                                        height: 1,
                                        color: ColorConstants.hint,
                                      ),
                                    ],
                                  ),
                                  focusedPinTheme: defaultPinTheme.copyWith(
                                    decoration:
                                        defaultPinTheme.decoration!.copyWith(
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: ColorConstants.primaryBlue,
                                          width: 1.5),
                                    ),
                                  ),
                                  submittedPinTheme: defaultPinTheme.copyWith(
                                    decoration:
                                        defaultPinTheme.decoration!.copyWith(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: ColorConstants.primaryBlue,
                                          width: 1.5),
                                    ),
                                  ),
                                  errorPinTheme: defaultPinTheme.copyBorderWith(
                                    border: Border.all(
                                        color: CupertinoColors.systemRed),
                                  ),
                                )),
                                const SizedBox(height: 48),
                                Align(
                                    alignment: Alignment.centerRight,
                                    child: GestureDetector(
                                        onTap: onResend,
                                        child: const Text(
                                          'Resend',
                                          style: TextStyle(
                                              color:
                                                  ColorConstants.primaryBlue),
                                        ))),
                              ],
                            ),
                          ),
                          const SizedBox(height: 80),
                          SizedBox(
                              width: double.infinity,
                              child: MyButton(
                                  isDoingAction: isUploading,
                                  onPressed: onVerify,
                                  buttonText: "Verify"))
                        ]))))));
  }
}
