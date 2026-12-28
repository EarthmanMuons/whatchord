import 'package:material_ui/material_ui.dart';

/// Colors for a chord symbol, where the root stands out from the rest.
@immutable
class ChordColors extends ThemeExtension<ChordColors> {
  const ChordColors({
    required this.root,
    required this.detail,
    required this.bass,
  });

  /// The colors for a chord on a plain page in [scheme].
  ChordColors.fromScheme(ColorScheme scheme)
    : root = scheme.primary,
      detail = scheme.onSurface,
      bass = scheme.onSurfaceVariant;

  static ChordColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<ChordColors>() ??
        ChordColors.fromScheme(theme.colorScheme);
  }

  final Color root;

  /// Quality and extensions.
  final Color detail;

  /// The slash and the bass after it, a step quieter than the chord.
  final Color bass;

  @override
  ChordColors copyWith({Color? root, Color? detail, Color? bass}) =>
      ChordColors(
        root: root ?? this.root,
        detail: detail ?? this.detail,
        bass: bass ?? this.bass,
      );

  @override
  ChordColors lerp(ChordColors? other, double t) {
    if (other == null) return this;
    return ChordColors(
      root: Color.lerp(root, other.root, t)!,
      detail: Color.lerp(detail, other.detail, t)!,
      bass: Color.lerp(bass, other.bass, t)!,
    );
  }
}
