part of "register_view.dart";

mixin RegisterViewMixin on State<RegisterView> {
  late TextEditingController _emailTextEditingController;
  late TextEditingController _passwordTextEditingController;
  late TextEditingController _confirmTextEditingController;
  bool showPassword = false;
  late final FocusNode focusNode;

  @override
  void initState() {
    super.initState();
    _emailTextEditingController = TextEditingController();
    _passwordTextEditingController = TextEditingController();
    _confirmTextEditingController = TextEditingController();
    focusNode = FocusNode();
  }

  @override
  void dispose() {
    super.dispose();
    _emailTextEditingController.dispose();
    _passwordTextEditingController.dispose();
    _confirmTextEditingController.dispose();
    focusNode.dispose();
  }

  onRegister() async {
    String email = _emailTextEditingController.text;
    String password = _passwordTextEditingController.text;
    String confirm = _confirmTextEditingController.text;
    if (!AppHelper.isValidEmail(email: email)) {
      AppHelper.showAlert(context: context, content: 'Invalid Email');
    } else if (password != confirm) {
      AppHelper.showAlert(context: context, content: 'Password does not match');
    } else {
      AppHelper.setShowLoading(true);
      User? user;
      try {
        user = await AuthService.signUp(email, password);
        context.replace('/verify',
            extra: {'user_id': user.uid, 'email': user.email});
      } on FirebaseAuthException catch (e) {
        String message = "Unknown error";
        if (e.code == 'email-already-in-use') {
          message = "Email already exists";
        } else if (e.code == 'invalid-email') {
          message = "Invalid email";
        } else if (e.code == 'weak-password') {
          message = "Password is too weak";
        }
        AppHelper.showAlert(context: context, content: message);
      } finally {
        AppHelper.setShowLoading(false);
      }
    }
  }
}
