import '../../models/chord_identity.dart';
import '../../models/tonality.dart';
import '../../services/chord_quality_intervals.dart';
import '../../services/scale_harmonizer.dart';
import '../models/chord_symbol.dart';
import 'chord_long_form_formatter.dart';
import 'chord_symbol_builder.dart';
import 'note_display_formatter.dart';

/// The display chord symbol for one diatonic scale degree, honoring the 7ths
/// toggle. Shared by the degree list and the scale copy menu so both spell the
/// same chord identically.
String scaleDegreeChordSymbol({
  required ScaleDegreeHarmony degree,
  required bool showSevenths,
  required Tonality tonality,
  required ChordNotationStyle notation,
  required NoteNameSystem noteNameSystem,
}) => scaleDegreeChordSymbolParts(
  degree: degree,
  showSevenths: showSevenths,
  tonality: tonality,
  notation: notation,
  noteNameSystem: noteNameSystem,
).toString();

/// The parts of [scaleDegreeChordSymbol], for lettering the root on its own.
ChordSymbolDisplayParts scaleDegreeChordSymbolParts({
  required ScaleDegreeHarmony degree,
  required bool showSevenths,
  required Tonality tonality,
  required ChordNotationStyle notation,
  required NoteNameSystem noteNameSystem,
}) {
  final identity = _identity(degree, showSevenths: showSevenths);
  final symbol = ChordSymbolBuilder.fromIdentity(
    identity: identity,
    tonality: tonality,
    notation: notation,
    rootName: degree.rootName,
  );
  return chordSymbolDisplayParts(symbol, noteNameSystem: noteNameSystem);
}

/// Spoken name of the chord on one scale degree, e.g. "F sharp minor seventh".
String scaleDegreeChordSpokenName({
  required ScaleDegreeHarmony degree,
  required bool showSevenths,
  required Tonality tonality,
  required NoteNameSystem noteNameSystem,
}) => ChordLongFormFormatter.format(
  identity: _identity(degree, showSevenths: showSevenths),
  tonality: tonality,
  noteNameSystem: noteNameSystem,
  accidentalStyle: ChordLongFormAccidentalStyle.plainText,
  rootNameOverride: degree.rootName,
);

/// Spoken form of a degree label, e.g. "flat 3" for "♭3".
String spokenDegreeLabel(String degreeLabel) => degreeLabel
    .replaceAll('𝄫', 'double flat ')
    .replaceAll('𝄪', 'double sharp ')
    .replaceAll('♭♭', 'double flat ')
    .replaceAll('♯♯', 'double sharp ')
    .replaceAll('♭', 'flat ')
    .replaceAll('♯', 'sharp ');

ChordIdentity _identity(
  ScaleDegreeHarmony degree, {
  required bool showSevenths,
}) {
  final quality = showSevenths ? degree.seventhQuality : degree.triadQuality;
  return ChordIdentity(
    rootPc: degree.rootPc,
    bassPc: degree.rootPc,
    quality: quality,
    presentIntervalsMask: quality.canonicalMask,
  );
}
