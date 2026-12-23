import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/features/input/input.dart';

import 'midi_input_notifier.dart';

const bool _audioDebug = bool.fromEnvironment('AUDIO_DEBUG');

/// Key strikes and releases, for the audio monitor.
final midiNoteEventsProvider = Provider.autoDispose<Stream<InputNoteEvent>>((
  ref,
) {
  final input = ref.watch(midiInputProvider.notifier);
  return input.watchEvents().expand((event) {
    final note = _noteEvent(event);
    if (note == null) return const [];
    if (_audioDebug) {
      debugPrint(
        '[AUDIO_IN] ${note.type.name} note=${note.noteNumber} '
        'vel=${note.velocity}',
      );
    }
    return [note];
  });
});

InputNoteEvent? _noteEvent(InputTemporalEvent event) => switch (event) {
  InputTemporalNoteOnEvent(:final noteNumber, :final velocity) =>
    InputNoteEvent(
      type: InputNoteEventType.noteOn,
      noteNumber: noteNumber,
      velocity: velocity,
    ),
  InputTemporalNoteOffEvent(:final noteNumber, :final velocity) =>
    InputNoteEvent(
      type: InputNoteEventType.noteOff,
      noteNumber: noteNumber,
      velocity: velocity,
    ),
  InputTemporalPedalEvent() || InputTemporalResetEvent() => null,
};
