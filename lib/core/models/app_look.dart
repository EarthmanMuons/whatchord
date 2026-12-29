import 'package:material_ui/material_ui.dart';

/// How the app is colored: with the system, light, dark, or filled with the
/// palette's own color.
enum AppLook {
  system,
  light,
  dark,
  colorful;

  String get label => switch (this) {
    AppLook.system => 'System',
    AppLook.light => 'Light',
    AppLook.dark => 'Dark',
    AppLook.colorful => 'Colorful',
  };

  ThemeMode get themeMode => switch (this) {
    AppLook.system => ThemeMode.system,
    AppLook.light => ThemeMode.light,
    AppLook.dark || AppLook.colorful => ThemeMode.dark,
  };
}
