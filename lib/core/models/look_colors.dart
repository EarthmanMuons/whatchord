import 'package:material_ui/material_ui.dart';

/// Colors that differ by look and that [ColorScheme] has no role for.
class LookColors extends ThemeExtension<LookColors> {
  const LookColors({
    required this.piano,
    required this.panel,
    required this.underline,
  });

  static LookColors of(BuildContext context) =>
      Theme.of(context).extension<LookColors>()!;

  /// The scheme the piano is drawn in. A colorful page keeps the light piano,
  /// so held keys look the same on it.
  final ColorScheme piano;

  /// The background of a selection sheet.
  final Color panel;

  /// The hand-drawn stroke under the first step of the guide.
  final Color underline;

  @override
  LookColors copyWith({ColorScheme? piano, Color? panel, Color? underline}) =>
      LookColors(
        piano: piano ?? this.piano,
        panel: panel ?? this.panel,
        underline: underline ?? this.underline,
      );

  @override
  LookColors lerp(LookColors? other, double t) {
    if (other == null) return this;
    return LookColors(
      piano: ColorScheme.lerp(piano, other.piano, t),
      panel: Color.lerp(panel, other.panel, t)!,
      underline: Color.lerp(underline, other.underline, t)!,
    );
  }
}
