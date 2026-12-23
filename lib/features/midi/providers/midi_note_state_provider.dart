import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/midi_note_state.dart';
import 'midi_input_notifier.dart';

/// What the connected device is holding.
final midiNoteStateProvider = Provider<MidiNoteState>(
  (ref) => ref.watch(midiInputProvider),
);

/// MIDI note numbers for keyboard highlighting.
final midiSoundingNoteNumbersProvider = Provider<Set<int>>((ref) {
  return ref.watch(midiNoteStateProvider.select((s) => s.soundingNoteNumbers));
});

/// Sustain pedal state, from the hardware or the on-screen pedal.
final midiPedalDownProvider = Provider<bool>((ref) {
  return ref.watch(midiNoteStateProvider.select((s) => s.isPedalDown));
});
