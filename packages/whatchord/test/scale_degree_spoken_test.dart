import 'package:test/test.dart';

import 'package:whatchord/whatchord.dart';

void main() {
  test('degree labels are spoken as words', () {
    expect(spokenDegreeLabel('2'), '2');
    expect(spokenDegreeLabel('♭3'), 'flat 3');
    expect(spokenDegreeLabel('♯4'), 'sharp 4');
    expect(spokenDegreeLabel('𝄫7'), 'double flat 7');
    expect(spokenDegreeLabel('♭♭7'), 'double flat 7');
    expect(spokenDegreeLabel('𝄪4'), 'double sharp 4');
  });

  group('scale chords are spoken by name', () {
    String spoken(
      Tonic tonic,
      int ordinal, {
      bool sevenths = true,
      NoteNameSystem noteNameSystem = NoteNameSystem.international,
    }) => scaleDegreeChordSpokenName(
      degree: ScaleHarmonizer.harmonize(
        Scale(tonic, ScaleKind.major),
      ).degrees[ordinal - 1],
      showSevenths: sevenths,
      tonality: Tonality(tonic, TonalityMode.major),
      noteNameSystem: noteNameSystem,
    );

    test('a diminished triad gains a half-diminished seventh', () {
      expect(spoken(Tonic.c, 7, sevenths: false), 'B diminished');
      expect(spoken(Tonic.c, 7), 'B half-diminished seventh');
    });

    test('roots keep the spelling of the scale', () {
      expect(spoken(Tonic.fSharp, 7), 'E sharp half-diminished seventh');
      expect(spoken(Tonic.gFlat, 4), 'C flat major seventh');
    });

    test('roots follow the note naming system', () {
      String second(NoteNameSystem system) =>
          spoken(Tonic.a, 2, noteNameSystem: system);
      expect(second(NoteNameSystem.german), 'H minor seventh');
      expect(second(NoteNameSystem.fixedDo), 'Si minor seventh');
    });
  });
}
