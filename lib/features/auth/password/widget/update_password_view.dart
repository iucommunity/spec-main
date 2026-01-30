import 'package:flutter/cupertino.dart';
import 'package:iconly/iconly.dart';
import 'package:spectraven/common/components/new/my_input.dart';

class UpdatePasswordView extends StatefulWidget {
  final TextEditingController passwordController;
  final TextEditingController confirmController;
  const UpdatePasswordView(
      {super.key,
      required this.passwordController,
      required this.confirmController});
  @override
  State<UpdatePasswordView> createState() => _UpdatePasswordViewState();
}

class _UpdatePasswordViewState extends State<UpdatePasswordView> {
  bool showPassword = false;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      const SizedBox(height: 20),
      MyInput(
        label: 'NEW PASSWORD',
        obscureText: !showPassword,
        controller: widget.passwordController,
        prefixIcon: Icon(IconlyLight.lock),
        suffixIcon: GestureDetector(
            onTap: () {
              setState(() {
                showPassword = !showPassword;
              });
            },
            child: Icon(showPassword ? IconlyLight.show : IconlyLight.hide)),
      ),
      const SizedBox(height: 12),
      MyInput(
        label: 'CONFIRM PASSWORD',
        obscureText: !showPassword,
        controller: widget.confirmController,
        prefixIcon: Icon(IconlyLight.lock),
        suffixIcon: GestureDetector(
            onTap: () {
              setState(() {
                showPassword = !showPassword;
              });
            },
            child: Icon(showPassword ? IconlyLight.show : IconlyLight.hide)),
      ),
    ]);
  }
}
