part of "password_reset_verify_code.dart";

mixin PasswordResetVerifyViewMixin on State<PasswordResetVerifyCode> {
  final defaultPinTheme = PinTheme(
    width: 62,
    height: 70,
    textStyle: const TextStyle(
      fontSize: 48,
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w300,
    ),
    decoration: BoxDecoration(
      color: AppColors.glassFillLight,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      border: Border.all(color: AppColors.glassBorder, width: 1),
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
