import 'package:material_ui/material_ui.dart';

import '../models/app_look.dart';
import '../models/app_palette.dart';
import '../services/app_theme_builder.dart';

class PaletteSwatch extends StatelessWidget {
  const PaletteSwatch({super.key, required this.palette, required this.look});

  final AppPalette palette;
  final AppLook look;

  static const double _size = 18;

  @override
  Widget build(BuildContext context) {
    final color = look == AppLook.colorful
        ? palette.pageColor
        : colorSchemeFor(
            palette,
            Theme.of(context).brightness,
          ).primaryContainer;
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: cs.outlineVariant),
      ),
    );
  }
}
