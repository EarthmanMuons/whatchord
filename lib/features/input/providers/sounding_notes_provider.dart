import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/features/demo/demo.dart';
import 'package:whatchord_app/features/midi/midi.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import '../models/sounding_note.dart';
import 'sounding_note_numbers_providers.dart';

final sustainedNoteNumbersProvider = Provider<Set<int>>((ref) {
  final demoEnabled = ref.watch(demoModeProvider);
  if (demoEnabled) return const <int>{};
  return ref.watch(midiNoteStateProvider.select((s) => s.sustained));
});

final soundingNotesProvider = Provider<List<SoundingNote>>((ref) {
  final midis = ref.watch(soundingNoteNumbersSortedProvider);
  if (midis.isEmpty) return const <SoundingNote>[];

  final sustained = ref.watch(sustainedNoteNumbersProvider);

  // Generic pitch-class names (fallback in non-chord modes).
  final pcNames = ref.watch(pitchClassNamesProvider);

  // Role-aware chord spellings (empty map outside chord mode / no best chord).
  final chordNamesByPc = ref.watch(chordMemberSpellingsByPcProvider);

  // Two notes are spelled to fit the interval between them.
  final interval = ref.watch(intervalSpellingProvider);

  return List<SoundingNote>.unmodifiable([
    for (final (i, midi) in midis.indexed)
      SoundingNote(
        noteNumber: midi,
        label: interval != null && i < 2
            ? (i == 0 ? interval.lower : interval.upper)
            : chordNamesByPc[midi % 12] ?? pcNames[midi % 12],
        isSustained: sustained.contains(midi),
      ),
  ]);
});
