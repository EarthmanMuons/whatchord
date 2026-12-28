import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/features/theory/theory.dart';

import '../services/note_picker.dart';
import 'option_strip.dart';

/// Picks a root or tonic as a letter and an accidental. Spellings missing from
/// [choices] are dimmed. The accidentals sit beside the letters where there is
/// room and below them otherwise.
class NotePicker extends StatelessWidget {
  const NotePicker({
    super.key,
    required this.value,
    required this.choices,
    required this.noteNameSystem,
    required this.onChanged,
    required this.slide,
  });

  final Tonic value;
  final List<Tonic> choices;
  final NoteNameSystem noteNameSystem;

  /// Receives a function from the note a slide began on to the new note.
  final ValueChanged<Tonic Function(Tonic from)> onChanged;
  final SlideCallbacks slide;

  @override
  Widget build(BuildContext context) {
    final letters = OptionStrip(
      slide: slide,
      minOptionWidth: 36,
      options: [
        for (final letter in noteLetters)
          _option(
            label: noteDisplayLabel(letter, noteNameSystem: noteNameSystem),
            selected: value.letter == letter,
            pick: (from) =>
                noteWithLetter(letter, current: from, choices: choices),
            spoken: (note) =>
                noteSemanticLabel(note.label, noteNameSystem: noteNameSystem),
            fallback: letter,
          ),
      ],
    );
    final accidentals = OptionStrip(
      slide: slide,
      minOptionWidth: 36,
      options: [
        for (final accidental in Accidental.values)
          _option(
            label: accidental.glyph,
            selected: Accidental.of(value) == accidental,
            pick: (from) =>
                noteWithAccidental(accidental, current: from, choices: choices),
            spoken: (_) => accidental.spoken,
            fallback: accidental.spoken,
          ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth >= 440
          ? Row(
              children: [
                Expanded(flex: 7, child: letters),
                const SizedBox(width: 10),
                Expanded(flex: 3, child: accidentals),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [letters, const SizedBox(height: 4), accidentals],
            ),
    );
  }

  StripOption _option({
    required String label,
    required bool selected,
    required Tonic? Function(Tonic from) pick,
    required String Function(Tonic note) spoken,
    required String fallback,
  }) {
    final note = pick(value);
    return StripOption(
      label: label,
      semanticLabel: note == null ? fallback : spoken(note),
      selected: selected,
      onSelected: note == null
          ? null
          : () => onChanged((from) => pick(from) ?? note),
    );
  }
}
