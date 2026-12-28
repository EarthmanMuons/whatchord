import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/theory/theory.dart';

List<CopyChoice> chordCopyChoices(
  ChordExample example, {
  required NoteNameSystem noteNameSystem,
}) {
  final presentation = example.presentation;
  return [
    CopyChoice(
      title: 'Chord symbol',
      icon: Icons.music_note,
      value: chordSymbolTextLabel(
        presentation.symbol,
        noteNameSystem: noteNameSystem,
      ),
      copiedLabel: 'chord symbol',
    ),
    CopyChoice(
      title: 'Chord tones',
      icon: Icons.piano,
      value: [
        for (final tone in example.members)
          noteDisplayLabel(tone, noteNameSystem: noteNameSystem),
      ].join('-'),
      copiedLabel: 'chord tones',
    ),
    CopyChoice(
      title: 'Chord degrees',
      icon: Icons.numbers,
      value: example.memberDegrees.map(toGlyphAccidentals).join(', '),
      copiedLabel: 'chord degrees',
    ),
    CopyChoice(
      title: 'Academic name',
      icon: Icons.notes,
      value: presentation.longLabel,
      copiedLabel: 'academic name',
    ),
    CopyChoice(
      title: 'Spoken name',
      icon: Icons.record_voice_over,
      value: presentation.spokenLabel,
      copiedLabel: 'spoken name',
    ),
    CopyChoice(
      title: 'Harte notation',
      icon: Icons.data_object,
      value: HarteChordFormatter.format(
        presentation.identity,
        rootName: presentation.symbol.root,
      ),
      copiedLabel: 'Harte notation',
    ),
  ];
}

List<CopyChoice> scaleCopyChoices({
  required String name,
  required ScaleToneSet tones,
  required ScaleHarmony? harmony,
  required bool showSevenths,
  required ChordNotationStyle notation,
  required NoteNameSystem noteNameSystem,
}) {
  String chord(ScaleDegreeHarmony degree) => scaleDegreeChordSymbol(
    degree: degree,
    showSevenths: showSevenths,
    tonality: Tonality(tones.scale.tonic, TonalityMode.major),
    notation: notation,
    noteNameSystem: noteNameSystem,
  );

  return [
    CopyChoice(
      title: 'Scale name',
      icon: Icons.label_outline,
      value: name,
      copiedLabel: 'scale name',
    ),
    CopyChoice(
      title: 'Scale tones',
      icon: Icons.piano,
      value: [
        for (final tone in tones.toneNames)
          noteDisplayLabel(tone, noteNameSystem: noteNameSystem),
      ].join('-'),
      copiedLabel: 'scale tones',
    ),
    CopyChoice(
      title: 'Scale formula',
      icon: Icons.numbers,
      value: tones.degreeLabels.join(', '),
      copiedLabel: 'scale formula',
    ),
    if (harmony != null)
      CopyChoice(
        title: 'Diatonic chords',
        icon: Icons.music_note,
        value: [
          for (final degree in harmony.degrees)
            '${showSevenths ? degree.seventhRoman : degree.triadRoman} '
                '${chord(degree)}',
        ].join(', '),
        copiedLabel: 'diatonic chords',
      ),
  ];
}
