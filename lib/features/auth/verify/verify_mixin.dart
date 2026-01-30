part of "verify_view.dart";

mixin VerifyViewMixin on State<VerifyView> {
  late final TextEditingController pinController;
  late final FocusNode focusNode;
  bool isPhoneValid = false;
  bool isUploading = false;
  final defaultPinTheme = PinTheme(
    width: 62,
    height: 70,
    textStyle: const TextStyle(fontSize: 48),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: ColorConstants.inputBorder, width: 1.5),
    ),
  );

  @override
  void initState() {
    super.initState();
    pinController = TextEditingController();
    focusNode = FocusNode();
    AuthService.sendVerificationEmail(widget.email).onError((e, t) {});
  }

  @override
  void dispose() {
    super.dispose();

    pinController.dispose();
    focusNode.dispose();
  }

  onResend() async {
    print(AuthService.me?.emailVerified);
    AppHelper.setShowLoading(true);
    try {
      await AuthService.sendVerificationEmail(widget.email);
      AppHelper.showAlert(
          context: context, content: "Successfully sent verification code");
    } catch (e) {
      print(e);
      AppHelper.showAlert(
          context: context, content: "Failed to send verification code");
    } finally {
      AppHelper.setShowLoading(false);
    }
  }

  onVerify() async {
    setState(() {
      isUploading = true;
    });

    AppHelper.setShowLoading(true);
    try {
      if (await AuthService.verifyCode(pinController.text, widget.email)) {
        context.go('/my_events');
      } else {
        AppHelper.showAlert(context: context, content: 'Verification failed');
      }
    } catch (e) {
      print(e);
      AppHelper.showAlert(context: context, content: 'Verification failed');
    } finally {
      AppHelper.setShowLoading(false);
      setState(() {
        isUploading = false;
      });
    }
  }
}
