import 'package:flutter/material.dart';

// class ColorConstants {
//   static const Color backgroundColor = Color(0xFFFBFBFB);
//   static const Color primaryBlue = Color(0xFF5669FF);
//   static const Color primaryPurple = Color(0xFF9F03FF);
// }
class ColorConstants {
  static const Color neutral1 = Color(0xFF807A7A);
  static const Color neutral2 = Color(0xFF807A7A);
  static const Color neutral3 = Color(0xFF807A7A);

  static const Color white = Colors.white;
  static const Color primaryBlue = Color(0xFF5669FF);
  static const Color field = Color(0xFF494949);
  static const Color green = Color(0xFF26EF76);
  static const Color red = Color(0xFFF40F39);
  static const Color inputBorder = Color(0xFFE4DFDF);
  static const Color border = Color(0x1AEAECED);
  static const Color icon = Color(0xFF807A7A);
  static const Color backgroundColor = Color(0xFFFBFBFB);
  static const Color primaryPurple = Color(0xFF9F03FF);
  static const Color typo = Color(0xFF120D26);
  static const Color hint = Color(0xFF747688);

  static const LinearGradient gradient = LinearGradient(colors: [
    ColorConstants.primaryBlue,
    ColorConstants.primaryPurple,
  ], begin: Alignment.topLeft, end: Alignment.bottomRight);
}

class TextStyles {
  static const TextStyle h2 =
      TextStyle(fontSize: 28, fontWeight: FontWeight.w600, height: 1);
  static const TextStyle h3 =
      TextStyle(fontSize: 24, fontWeight: FontWeight.w600, height: 1);
  static const TextStyle h4 =
      TextStyle(fontSize: 20, fontWeight: FontWeight.w600, height: 1.2);
  static const TextStyle h5 =
      TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.25);
  static const TextStyle textBold =
      TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.25);
  static const TextStyle text =
      TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.25);
  static const TextStyle buttonSmall =
      TextStyle(fontSize: 12, fontWeight: FontWeight.w500, height: 1);
  static const TextStyle textSmall =
      TextStyle(fontSize: 12, fontWeight: FontWeight.w400);
  static const TextStyle label =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w500, height: 13 / 13);
  static const TextStyle labelSmall =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w400, height: 1.25);
  static const TextStyle field =
      TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.5);
  static const TextStyle button =
      TextStyle(fontSize: 16, fontWeight: FontWeight.w500, height: 1.5);
  static const TextStyle date =
      TextStyle(fontSize: 10, fontWeight: FontWeight.w400, height: 1.3);
  static const TextStyle s14w600 =
      TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.4);
  static const TextStyle s14w400 =
      TextStyle(fontSize: 14, fontWeight: FontWeight.w400, height: 1.4);
  static const TextStyle s13w400 =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w400);
  static const TextStyle s13w500 =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w500);
}
// class TextStyles {
//   static const TextStyle h1bold =
//       TextStyle(fontSize: 18, fontWeight: FontWeight.w400, height: 25 / 18);
//   static const TextStyle h2 =
//       TextStyle(fontSize: 35, fontWeight: FontWeight.w400, height: 1);
//   static const TextStyle h4 =
//       TextStyle(fontSize: 24, fontWeight: FontWeight.w400);
//   static const TextStyle body2 =
//       TextStyle(fontSize: 15, fontWeight: FontWeight.w400, height: 25 / 15);
//   static const TextStyle body3 =
//       TextStyle(fontSize: 14, fontWeight: FontWeight.w400, height: 23 / 14);
//   static const TextStyle title1 =
//       TextStyle(fontSize: 18, fontWeight: FontWeight.w500, height: 34 / 18);
//   static const TextStyle title2 =
//       TextStyle(fontSize: 16, fontWeight: FontWeight.w500);
//   static const TextStyle title3 =
//       TextStyle(fontSize: 15, fontWeight: FontWeight.w400, height: 1);
//   static const TextStyle subtitle1 =
//       TextStyle(fontSize: 13, fontWeight: FontWeight.w400, height: 1);
//   static const TextStyle subtitle2 =
//       TextStyle(fontSize: 12, fontWeight: FontWeight.w400, height: 1);
//   static const TextStyle label =
//       TextStyle(fontSize: 13, fontWeight: FontWeight.w500, height: 13 / 13);
//   static const TextStyle button =
//       TextStyle(fontSize: 16, fontWeight: FontWeight.w400, letterSpacing: 1);
// }
