import 'package:material_ui/material_ui.dart';

class ThemeColor {
  static final ThemeColor _instance = ThemeColor._internal();

  ThemeColor._internal();
  factory ThemeColor() {
    return _instance;
  }

  Color configurationBoard = const Color.fromARGB(255, 45, 74, 168);
  Color configurationText = Colors.white;
}

class ThemeButton {
  static ButtonStyle elevated =
      ElevatedButton.styleFrom(backgroundColor: Colors.white);
}

class ThemeSize {
  static double title(BuildContext context) =>
      MediaQuery.of(context).size.height * 0.028;
  static double text(BuildContext context) =>
      MediaQuery.of(context).size.height * 0.019;
  static double smallText(BuildContext context) =>
      MediaQuery.of(context).size.height * 0.017;
  static double icon(BuildContext context) =>
      MediaQuery.of(context).size.height * 0.035;
}

class ThemePadding {
  static double normal(BuildContext context) =>
      MediaQuery.of(context).size.height * 0.015;
  static double interline(BuildContext context) =>
      MediaQuery.of(context).size.height * 0.005;
}
