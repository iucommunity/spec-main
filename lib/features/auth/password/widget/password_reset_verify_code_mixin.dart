part of "password_reset_verify_code.dart";

mixin PasswordResetVerifyViewMixin on State<PasswordResetVerifyCode> {
  final defaultPinTheme = PinTheme(
    width: 62,
    height: 70,
    textStyle: const TextStyle(fontSize: 48),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: ColorConstants.inputBorder, width: 1.5),
    ),
  );
  onResend() async {
    AppHelper.setShowLoading(true);
    try {
      await AuthService.sendVerificationEmail(widget.email);
      AppHelper.showAlert(
          context: context, content: "Successfully sent verification code");
    } catch (e) {
      AppHelper.showAlert(
          context: context, content: "Failed to send verification code");
    } finally {
      AppHelper.setShowLoading(false);
    }
  }
}
