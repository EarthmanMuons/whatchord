import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/features/explore/services/note_picker.dart';
import 'package:whatchord_app/features/theory/theory.dart';

void main() {
  test('any root can be picked as a letter and an accidental', () {
    final reachable = {
      for (final letter in noteLetters)
        for (final accidental in Accidental.values)
          noteWithAccidental(
            accidental,
            current: noteWithLetter(
              letter,
              current: Tonic.c,
              choices: Tonic.values,
            )!,
            choices: Tonic.values,
          ),
    };
    expect(reachable, Tonic.values.toSet());
  });

  test('a new letter keeps the accidental', () {
    expect(
      noteWithLetter('E', current: Tonic.bFlat, choices: Tonic.values),
      Tonic.eFlat,
    );
  });

  group('a scale without every spelling', () {
    final major = tonicChoicesForKind(ScaleKind.major);

    test('falls back to a spelling it offers', () {
      expect(major, isNot(contains(Tonic.gSharp)));
      expect(
        noteWithLetter('G', current: Tonic.cSharp, choices: major),
        Tonic.g,
      );
    });

    test('has no note for a missing accidental', () {
      expect(
        noteWithAccidental(Accidental.sharp, current: Tonic.g, choices: major),
        isNull,
      );
    });

    test('still reaches every tonic it offers', () {
      for (final kind in ScaleKind.values) {
        final choices = tonicChoicesForKind(kind);
        final reachable = {
          for (final letter in noteLetters)
            if (noteWithLetter(letter, current: Tonic.c, choices: choices)
                case final note?)
              for (final accidental in Accidental.values)
                ?noteWithAccidental(
                  accidental,
                  current: note,
                  choices: choices,
                ),
        };
        expect(reachable, choices.toSet(), reason: kind.name);
      }
    });
  });
}
