import 'package:flutter/foundation.dart';

import 'package:whatchord_app/features/theory/theory.dart';

import '../models/scale_menu.dart';

/// The scale being explored: a menu entry and a tonic it can be spelled from.
@immutable
class ScaleSelection {
  const ScaleSelection._(this.entry, this.tonic);

  /// The scale that goes with [tonality]. A minor key opens natural minor
  /// unless the chord came from its harmonic minor.
  factory ScaleSelection.forKey(
    Tonality tonality, {
    ScaleDegreeAnalysis? analysis,
  }) {
    final kind = tonality.isMajor
        ? ScaleKind.major
        : analysis?.source == ScaleDegreeSource.harmonicMinor
        ? ScaleKind.harmonicMinor
        : ScaleKind.aeolian;
    return ScaleSelection._(
      seedScaleEntry(kind),
      resolveScaleExplorerTonic(
        choices: tonicChoicesForKind(kind),
        pitchClass: tonality.tonic.pitchClass,
        exact: tonality.tonic,
        preferFlat: tonality.keySignature.prefersFlats,
      ),
    );
  }

  final ScaleMenuEntry entry;
  final Tonic tonic;

  ScaleKind get kind => entry.kind;
  Scale get scale => Scale(tonic, kind);
  List<Tonic> get tonicChoices => tonicChoicesForKind(kind);

  ScaleSelection withTonic(Tonic tonic) => ScaleSelection._(entry, tonic);

  /// Keeps the tonic, respelled when [entry] does not offer its spelling (G♯
  /// minor but not G♯ major).
  ScaleSelection withEntry(ScaleMenuEntry entry) => ScaleSelection._(
    entry,
    resolveScaleExplorerTonic(
      choices: tonicChoicesForKind(entry.kind),
      pitchClass: tonic.pitchClass,
      exact: tonic,
      preferFlat: tonic.isFlat,
    ),
  );

  @override
  bool operator ==(Object other) =>
      other is ScaleSelection && other.entry == entry && other.tonic == tonic;

  @override
  int get hashCode => Object.hash(entry, tonic);
}

/// The degree of [harmony] whose own chord has this root and quality, and
/// whether that is its seventh chord. Extensions do not matter, so G13 is still
/// the fifth degree of C major.
({int ordinal, bool seventh})? matchingScaleDegree({
  required ScaleHarmony? harmony,
  required int rootPc,
  required ChordQuality quality,
}) {
  for (final degree in harmony?.degrees ?? const <ScaleDegreeHarmony>[]) {
    if (degree.rootPc != rootPc) continue;
    if (degree.triadQuality == quality) {
      return (ordinal: degree.ordinal, seventh: false);
    }
    if (degree.seventhQuality == quality) {
      return (ordinal: degree.ordinal, seventh: true);
    }
  }
  return null;
}

Set<int> selectedDegreeChordMidi({
  required Scale scale,
  required ScaleHarmony? harmony,
  required int? selectedOrdinal,
  required bool showSevenths,
}) {
  if (selectedOrdinal == null || harmony == null) return const <int>{};

  final degree = harmony.degrees[selectedOrdinal - 1];
  return degreeChordMidi(scale, degree, seventh: showSevenths).toSet();
}

String? selectedScaleDegreeFunctionLabel({
  required Scale scale,
  required int? selectedOrdinal,
  required bool supportsChordHarmony,
}) {
  if (selectedOrdinal == null || !supportsChordHarmony) return null;

  final function = scaleDegreeFunction(scale, selectedOrdinal);
  final tendency = function.tendency;
  final text = tendency == null ? function.name : '${function.name}, $tendency';
  return '${text[0].toUpperCase()}${text.substring(1)}';
}

Tonic resolveScaleExplorerTonic({
  required List<Tonic> choices,
  required int pitchClass,
  Tonic? exact,
  required bool preferFlat,
}) {
  if (exact != null && choices.contains(exact)) return exact;

  final matches = choices
      .where((tonic) => tonic.pitchClass == pitchClass)
      .toList();
  if (matches.isEmpty) return choices.first;

  for (final tonic in matches) {
    if (preferFlat ? tonic.isFlat : tonic.isSharp) return tonic;
  }
  return matches.first;
}

bool keepsSelectedOrdinalForScaleChange({
  required ScaleKind current,
  required ScaleKind next,
}) {
  if (next.intervals.length != current.intervals.length) return false;
  return next.supportsChordHarmony;
}
