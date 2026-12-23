import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/features/input/models/input_temporal_event.dart';
import 'package:whatchord_app/features/input/providers/input_event_clock_provider.dart';

import '../domain/midi_input_reducer.dart';
import '../models/midi_note_state.dart';
import '../models/midi_source_message.dart';
import 'midi_ble_service_provider.dart';
import 'midi_device_manager.dart';

/// The MIDI input boundary: the only reader of the raw message stream.
///
/// Sounding state and the event stream both come from one [MidiInputReducer],
/// so they cannot disagree about what is held.
final midiInputProvider = NotifierProvider<MidiInputNotifier, MidiNoteState>(
  MidiInputNotifier.new,
);

class MidiInputNotifier extends Notifier<MidiNoteState> {
  final MidiInputReducer _reducer = MidiInputReducer();
  final StreamController<InputTemporalEvent> _events =
      StreamController<InputTemporalEvent>.broadcast(sync: true);
  late final InputEventClock _clock;

  /// Normalized events as they happen, without history. A consumer attaching
  /// partway through starts from [snapshot].
  Stream<InputTemporalEvent> watchEvents() => _events.stream;

  @override
  MidiNoteState build() {
    // Read, not watched: a rebuild would close the stream consumers hold.
    _clock = ref.read(inputEventClockProvider);
    final messages = ref
        .read(midiBleServiceProvider)
        .onMidiMessages
        .listen(
          _receive,
          onError: (Object error) {
            if (!kReleaseMode) debugPrint('MIDI message error: $error');
          },
        );
    ref.onDispose(() {
      unawaited(messages.cancel());
      unawaited(_events.close());
    });

    ref.listen<String?>(
      midiDeviceManagerProvider.select((s) => s.connectedDevice?.id),
      (_, next) => _publish(_reducer.adopt(next, timestampMs: _clock())),
    );
    _reducer.adopt(
      ref.read(midiDeviceManagerProvider).connectedDevice?.id,
      timestampMs: _clock(),
    );
    return _reducer.state;
  }

  InputTemporalEvent snapshot() => _reducer.snapshot(timestampMs: _clock());

  /// Drops held notes when their releases may have been missed, such as while
  /// the app was suspended.
  void reset() => _publish(_reducer.reset(timestampMs: _clock()));

  void toggleTouchPedal() => _publish(
    _reducer.setTouchPedal(!state.isTouchPedalDown, timestampMs: _clock()),
  );

  void _receive(MidiSourceMessage source) =>
      _publish(_reducer.receive(source, timestampMs: _clock()));

  void _publish(List<InputTemporalEvent> events) {
    events.forEach(_events.add);
    state = _reducer.state;
  }
}
