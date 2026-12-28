import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/features/explore/explore.dart';
import 'package:whatchord_app/features/explore/services/scale_selection.dart';
import 'package:whatchord_app/features/theory/theory.dart';

void main() {
  group('scale explorer selection helpers', () {
    test('resolves exact tonic when the scale offers it', () {
      expect(
        resolveScaleExplorerTonic(
          choices: const [Tonic.fSharp, Tonic.gFlat],
          pitchClass: 6,
          exact: Tonic.gFlat,
          preferFlat: false,
        ),
        Tonic.gFlat,
      );
    });

    test('uses spelling preference for enharmonic tonic choices', () {
      expect(
        resolveScaleExplorerTonic(
          choices: const [Tonic.fSharp, Tonic.gFlat],
          pitchClass: 6,
          preferFlat: true,
        ),
        Tonic.gFlat,
      );
      expect(
        resolveScaleExplorerTonic(
          choices: const [Tonic.fSharp, Tonic.gFlat],
          pitchClass: 6,
          preferFlat: false,
        ),
        Tonic.fSharp,
      );
    });

    test('keeps selected degree only for compatible harmonized scales', () {
      expect(
        keepsSelectedOrdinalForScaleChange(
          current: ScaleKind.major,
          next: ScaleKind.dorian,
        ),
        isTrue,
      );
      expect(
        keepsSelectedOrdinalForScaleChange(
          current: ScaleKind.major,
          next: ScaleKind.majorPentatonic,
        ),
        isFalse,
      );
    });

    test('formats selected degree function label', () {
      expect(
        selectedScaleDegreeFunctionLabel(
          scale: const Scale(Tonic.c, ScaleKind.major),
          selectedOrdinal: 5,
          supportsChordHarmony: true,
        ),
        'Dominant, pulls toward I',
      );
      expect(
        selectedScaleDegreeFunctionLabel(
          scale: const Scale(Tonic.c, ScaleKind.major),
          selectedOrdinal: null,
          supportsChordHarmony: true,
        ),
        isNull,
      );
    });
  });

  group('ScaleSelection', () {
    test('opens the scale of the key', () {
      final major = ScaleSelection.forKey(
        const Tonality(Tonic.g, TonalityMode.major),
      );
      expect((major.tonic, major.kind), (Tonic.g, ScaleKind.major));

      final minor = ScaleSelection.forKey(
        const Tonality(Tonic.a, TonalityMode.minor),
      );
      expect((minor.tonic, minor.kind), (Tonic.a, ScaleKind.aeolian));
    });

    test('respells a tonic the new scale does not offer', () {
      final selection = ScaleSelection.forKey(
        const Tonality(Tonic.gSharp, TonalityMode.minor),
      ).withEntry(seedScaleEntry(ScaleKind.major));
      expect(selection.tonic, Tonic.aFlat);
      expect(selection.tonicChoices, contains(selection.tonic));
    });
  });

  group('matchingScaleDegree', () {
    final harmony = ScaleHarmonizer.harmonize(
      const Scale(Tonic.c, ScaleKind.major),
    );

    test('matches triads and sevenths', () {
      expect(
        matchingScaleDegree(
          harmony: harmony,
          rootPc: 7,
          quality: ChordQuality.major,
        ),
        (ordinal: 5, seventh: false),
      );
      expect(
        matchingScaleDegree(
          harmony: harmony,
          rootPc: 11,
          quality: ChordQuality.halfDiminished7,
        ),
        (ordinal: 7, seventh: true),
      );
    });

    test('ignores chords from outside the scale', () {
      expect(
        matchingScaleDegree(
          harmony: harmony,
          rootPc: 2,
          quality: ChordQuality.dominant7,
        ),
        isNull,
      );
      expect(
        matchingScaleDegree(
          harmony: null,
          rootPc: 0,
          quality: ChordQuality.major,
        ),
        isNull,
      );
    });
  });
}
