import 'package:flutter/cupertino.dart';
import 'package:spectraven/common/components/new/my_button.dart';
import 'package:spectraven/common/helpers/app_helper.dart';
import 'package:spectraven/core/constants/app_constants.dart';
import 'package:spectraven/core/services/auth_service.dart';
import 'package:spectraven/features/auth/password/widget/confirm_email.dart';
import 'package:spectraven/features/auth/password/widget/password_reset_verify_code.dart';
import 'package:spectraven/features/auth/password/widget/update_password_view.dart';
import 'package:go_router/go_router.dart';
import 'package:pinput/pinput.dart';
part "forgot_password_view_mixin.dart";

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});
  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView>
    with ForgotPasswordViewMixin {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: CupertinoPageScaffold(
            navigationBar: CupertinoNavigationBar(
              middle: Text(
                "Reset Password",
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const SizedBox(height: 32),
                    step == 0
                        ? ConfirmEmail(emailController: emailController)
                        : step == 1
                            ? PasswordResetVerifyCode(
                                email: emailController.text,
                                pinController: pinController,
                                pinTheme: defaultPinTheme)
                            : UpdatePasswordView(
                                confirmController: confirmController,
                                passwordController: passwordController),
                    const SizedBox(height: 48),
                    SizedBox(
                        width: double.infinity,
                        child: MyButton(
                            isDoingAction: isUploading,
                            onPressed: onContinue,
                            buttonText: step == 0
                                ? "Continue"
                                : step == 1
                                    ? "Verify"
                                    : "Update password"))
                  ],
                ),
              ),
            )));
  }
}
