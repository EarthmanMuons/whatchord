import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Rules for text beside or inside controls. It grows to twice its size, and
/// layouts that need the width of small text change shape on the way there.
abstract final class LargeText {
  static const maxScale = 2.0;

  static TextScaler scalerOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: maxScale);

  /// Whether text is too large for layouts that put it side by side.
  static bool of(BuildContext context) =>
      scalerOf(context).scale(16) > 16 * 1.4;

  /// The height for a control around [text] logical pixels of unscaled text,
  /// which stays at [min] until the text needs more.
  static double heightOf(
    BuildContext context, {
    required double text,
    double padding = 12,
    double min = 48,
  }) => math.max(min, scalerOf(context).scale(text).ceilToDouble() + padding);
}
