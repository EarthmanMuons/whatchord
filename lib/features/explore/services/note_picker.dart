import 'package:whatchord_app/features/theory/theory.dart';

/// The accidental half of a note picked as a letter and an accidental.
enum Accidental {
  flat('b', '♭', 'Flat'),
  natural('', '♮', 'Natural'),
  sharp('#', '♯', 'Sharp');

  const Accidental(this.suffix, this.glyph, this.spoken);

  final String suffix;
  final String glyph;
  final String spoken;

  static Accidental of(Tonic note) => note.isFlat
      ? flat
      : note.isSharp
      ? sharp
      : natural;
}

const noteLetters = ['C', 'D', 'E', 'F', 'G', 'A', 'B'];

/// [letter] with the accidental of [current], or the plainest accidental that
/// [choices] offers on that letter. Null when it offers none.
Tonic? noteWithLetter(
  String letter, {
  required Tonic current,
  required List<Tonic> choices,
}) {
  for (final accidental in [
    Accidental.of(current),
    Accidental.natural,
    Accidental.flat,
    Accidental.sharp,
  ]) {
    final note = _note(letter, accidental, choices);
    if (note != null) return note;
  }
  return null;
}

/// The letter of [current] with [accidental], or null when [choices] does not
/// offer it.
Tonic? noteWithAccidental(
  Accidental accidental, {
  required Tonic current,
  required List<Tonic> choices,
}) => _note(current.letter, accidental, choices);

Tonic? _note(String letter, Accidental accidental, List<Tonic> choices) {
  final note = Tonic.tryFromLabel('$letter${accidental.suffix}');
  return choices.contains(note) ? note : null;
}
