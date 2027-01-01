import 'package:test/test.dart';

import 'package:whatchord/whatchord.dart';

void main() {
  const cMajor = Tonality(Tonic.c, TonalityMode.major);

  (String, String) spell(int lower, int upper, {Tonality tonality = cMajor}) {
    final pair = spellInterval(
      lowerPc: lower,
      upperPc: upper,
      tonality: tonality,
    );
    return (pair.lower, pair.upper);
  }

  group('spellInterval', () {
    test('keeps the key\'s spelling when its letters fit', () {
      expect(spell(0, 4), ('C', 'E'));
      expect(spell(0, 6), ('C', 'F#'));
      expect(spell(11, 5), ('B', 'F'));
      expect(spell(0, 0), ('C', 'C'));
    });

    test('respells to match the interval name', () {
      expect(spell(0, 3), ('C', 'Eb'));
      expect(spell(10, 2), ('Bb', 'D'));
      expect(spell(10, 5), ('Bb', 'F'));
    });

    test('keeps written names when their letters fit', () {
      final fourth = spellInterval(
        lowerPc: 3,
        upperPc: 8,
        tonality: cMajor,
        written: (lower: 'Eb', upper: 'Ab'),
      );
      expect((fourth.lower, fourth.upper), ('Eb', 'Ab'));

      final third = spellInterval(
        lowerPc: 3,
        upperPc: 7,
        tonality: cMajor,
        written: (lower: 'D#', upper: 'G'),
      );
      expect((third.lower, third.upper), ('Eb', 'G'));
    });

    test('letters always span the named interval', () {
      const letters = 'CDEFGAB';
      const steps = {
        1: {1},
        2: {1},
        3: {2},
        4: {2},
        5: {3},
        6: {3, 4},
        7: {4},
        8: {5},
        9: {5},
        10: {6},
        11: {6},
      };
      for (final signature in keySignatures) {
        for (final tonality in [
          signature.relativeMajor,
          signature.relativeMinor,
        ]) {
          for (var lower = 0; lower < 12; lower++) {
            for (final MapEntry(key: semitones, value: spans)
                in steps.entries) {
              final upper = (lower + semitones) % 12;
              final (low, high) = spell(lower, upper, tonality: tonality);
              expect(pitchClassFromNoteName(low), lower);
              expect(pitchClassFromNoteName(high), upper);
              expect(
                spans,
                contains(
                  (letters.indexOf(high[0]) - letters.indexOf(low[0])) % 7,
                ),
                reason: '$low to $high in $tonality',
              );
            }
          }
        }
      }
    });
  });
}
