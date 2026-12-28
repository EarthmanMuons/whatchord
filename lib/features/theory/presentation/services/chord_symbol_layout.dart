import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:whatchord/whatchord.dart';

/// Sizes a chord symbol may take, as fractions of its largest size. Fixed steps
/// keep the symbol from wobbling between nearly equal sizes as chords change.
const chordSymbolSizeSteps = [1.0, 0.9, 0.8, 0.7, 0.6, 0.5, 0.42];

/// The size and line count chosen for a chord symbol.
@immutable
class ChordSymbolLayout {
  const ChordSymbolLayout({required this.scale, required this.twoLines});

  /// Fraction of the largest size.
  final double scale;
  final bool twoLines;

  @override
  bool operator ==(Object other) =>
      other is ChordSymbolLayout &&
      other.scale == scale &&
      other.twoLines == twoLines;

  @override
  int get hashCode => Object.hash(scale, twoLines);

  @override
  String toString() => 'ChordSymbolLayout($scale, twoLines: $twoLines)';
}

/// Picks the largest step at which a symbol fits. It moves to two lines only
/// when that makes the symbol larger, and shrinks below the smallest step only
/// when nothing else fits.
///
/// Sizes are measured at full scale. [twoLine] is null when the symbol has
/// nowhere to break.
ChordSymbolLayout resolveChordSymbolLayout({
  required ({double width, double height}) oneLine,
  required ({double width, double height})? twoLine,
  required double maxWidth,
  required double maxHeight,
}) {
  double limit(({double width, double height}) size) => math.min(
    size.width <= 0 ? double.infinity : maxWidth / size.width,
    size.height <= 0 ? double.infinity : maxHeight / size.height,
  );
  double snap(double limit) => chordSymbolSizeSteps.firstWhere(
    (step) => step <= limit,
    orElse: () => math.max(0, limit),
  );

  final one = snap(limit(oneLine));
  final two = twoLine == null ? 0.0 : snap(limit(twoLine));
  return two > one
      ? ChordSymbolLayout(scale: two, twoLines: true)
      : ChordSymbolLayout(scale: one, twoLines: false);
}

/// Where a long symbol breaks: its closing group and bass move to the second
/// line (`E♭maj7` then `(♯11,♭13)/B♭`). Null when there is nothing to move.
({String quality, String group})? splitChordSymbol(
  ChordSymbolDisplayParts parts,
) {
  final quality = parts.quality;
  final open = quality.endsWith(')') ? quality.lastIndexOf('(') : -1;
  if (open < 0) {
    return parts.hasBass ? (quality: quality, group: '') : null;
  }
  return (quality: quality.substring(0, open), group: quality.substring(open));
}
