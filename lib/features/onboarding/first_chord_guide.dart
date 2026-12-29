import 'package:flutter/foundation.dart';

import 'package:whatchord_app/features/theory/theory.dart';

/// What the first-chord guide says next.
@immutable
class FirstChordGuide {
  const FirstChordGuide({
    required this.title,
    required this.hint,
    this.nextPitchClass,
    this.isStart = false,
    this.canFinish = false,
  });

  /// The step for the notes entered so far. It leads to C major and then
  /// Cmaj7, but any three different notes make a first chord.
  factory FirstChordGuide.forNotes(
    List<int> pitchClasses, {
    NoteNameSystem noteNameSystem = NoteNameSystem.international,
  }) {
    String name(int note) =>
        noteDisplayLabel(_names[note]!, noteNameSystem: noteNameSystem);
    final notes = pitchClasses.toSet();
    final onPath =
        notes.isEmpty ||
        (pitchClasses.first == _path.first && notes.every(_path.contains));

    if (setEquals(notes, _path.toSet())) {
      return FirstChordGuide(
        title: "That's your first chord",
        hint: 'Add ${name(_seventh)} to see it change.',
        nextPitchClass: _seventh,
        canFinish: true,
      );
    }
    if (setEquals(notes, {..._path, _seventh})) {
      return const FirstChordGuide(
        title: 'One note, a new name',
        hint: 'Keep adding notes if you like.',
        canFinish: true,
      );
    }
    if (notes.length >= 3) {
      return const FirstChordGuide(
        title: "That's your first chord",
        hint: 'Keep adding notes if you like.',
        canFinish: true,
      );
    }
    if (!onPath) {
      return FirstChordGuide(
        title: notes.length == 1 ? 'Add another note' : 'Add one more note',
        hint: 'Three different notes make a chord.',
      );
    }

    final next = _path.firstWhere((note) => !notes.contains(note));
    return FirstChordGuide(
      title: '${notes.isEmpty ? 'Tap' : 'Now tap'} ${name(next)}',
      hint: switch (notes.length) {
        0 => 'Or connect a MIDI keyboard to play.',
        1 => 'Two notes make an interval.',
        _ => 'A third note makes it a chord.',
      },
      nextPitchClass: next,
      isStart: notes.isEmpty,
    );
  }

  static const _path = [0, 4, 7];
  static const _seventh = 11;
  static const _names = {0: 'C', 4: 'E', 7: 'G', 11: 'B'};

  final String title;
  final String hint;

  /// The note to point out on the pad, if any.
  final int? nextPitchClass;

  /// Whether this is the first thing the guide asks for.
  final bool isStart;

  /// Whether there is a chord, so the guide can end.
  final bool canFinish;
}
