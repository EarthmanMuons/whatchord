import 'package:material_ui/material_ui.dart';

enum AppPalette { blue, teal, green, orange, pink, purple, neutral }

extension AppPaletteProperties on AppPalette {
  String get label => switch (this) {
    AppPalette.blue => 'Blue',
    AppPalette.teal => 'Teal',
    AppPalette.green => 'Green',
    AppPalette.orange => 'Orange',
    AppPalette.pink => 'Pink',
    AppPalette.purple => 'Purple',
    AppPalette.neutral => 'Neutral',
  };

  Color get seedColor => switch (this) {
    AppPalette.blue => Color(0xFF1E90FF),
    AppPalette.teal => const Color(0xFF17CDB9),
    AppPalette.green => const Color(0xFF63A002),
    AppPalette.orange => const Color(0XFFF8A960),
    AppPalette.pink => const Color(0xFFFF69B4),
    AppPalette.purple => const Color(0xFF6750A4),
    AppPalette.neutral => const Color(0xFF6B6B6B),
  };
}
