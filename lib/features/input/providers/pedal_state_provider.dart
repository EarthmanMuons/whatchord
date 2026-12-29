import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/features/demo/demo.dart';
import 'package:whatchord_app/features/midi/midi.dart';

import '../adapters/demo_input_adapter.dart';
import '../adapters/midi_input_adapter.dart';
import '../models/input_pedal_state.dart';

final inputPedalStateProvider = Provider<InputPedalState>((ref) {
  final demoEnabled = ref.watch(demoModeProvider);
  if (demoEnabled) {
    final isDown = ref.watch(demoPedalDownSource);
    return InputPedalState(isDown: isDown, source: InputPedalSource.demo);
  }

  final isDown = ref.watch(midiPedalDownSource);
  final isTouch = ref.watch(
    midiNoteStateProvider.select((s) => s.isTouchPedalDown),
  );

  return InputPedalState(
    isDown: isDown,
    source: isTouch ? InputPedalSource.touch : InputPedalSource.midi,
  );
});

/// Whether the sustain pedal is held on by a tap on the screen.
final pedalLatchedProvider = Provider<bool>((ref) {
  final pedal = ref.watch(inputPedalStateProvider);
  return pedal.isDown && pedal.source == InputPedalSource.touch;
});

/// Whether the sostenuto pedal is down, or null while there is none to show.
final inputSostenutoDownProvider = Provider<bool?>((ref) {
  if (ref.watch(demoModeProvider)) return null;
  return ref.watch(midiNoteStateProvider.select((s) => s.isSostenutoDown));
});

final inputPedalControllerProvider = Provider<InputPedalController>((ref) {
  return InputPedalController(ref);
});

class InputPedalController {
  final Ref ref;

  InputPedalController(this.ref);

  void toggle() {
    final demoEnabled = ref.read(demoModeProvider);
    if (demoEnabled) {
      ref.read(demoNoteStateProvider.notifier).togglePedal();
      return;
    }

    ref.read(midiInputProvider.notifier).toggleTouchPedal();
  }
}
