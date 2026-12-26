import 'package:whatchord_app/features/input/models/input_temporal_event.dart';

import '../models/midi_constants.dart';
import '../models/midi_message.dart';
import '../models/midi_note_state.dart';
import '../models/midi_source_message.dart';

/// The single interpretation of live MIDI input.
///
/// Every method returns the normalized events that carry a consumer from the
/// previous [state] to the current one, so replaying the events always
/// reproduces the state.
///
/// Notes are owned per channel, so releasing a pitch on one channel does not
/// end the same pitch held on another. The pedal applies to the whole device,
/// because MPE controllers send it on a different channel than their notes.
class MidiInputReducer {
  final Map<int?, Set<int>> _pressedByChannel = {};
  final Set<int> _sustained = {};
  bool _hardwarePedalDown = false;
  bool _touchPedalDown = false;
  String? _deviceId;

  bool get _pedalDown => _hardwarePedalDown || _touchPedalDown;

  Set<int> get _pressed => {
    for (final notes in _pressedByChannel.values) ...notes,
  };

  MidiNoteState get state => MidiNoteState(
    pressed: Set.unmodifiable(_pressed),
    sustained: Set.unmodifiable(_sustained),
    isPedalDown: _pedalDown,
    isTouchPedalDown: _touchPedalDown,
  );

  /// Admits input from [deviceId] only, or from nothing when null.
  ///
  /// Losing the device also releases the touch pedal.
  List<InputTemporalEvent> adopt(String? deviceId, {required int timestampMs}) {
    if (deviceId == _deviceId) return const [];
    final hadDevice = _deviceId != null;
    _deviceId = deviceId;
    if (hadDevice) _touchPedalDown = false;
    return reset(timestampMs: timestampMs);
  }

  /// Forgets everything the device was holding, because its releases may never
  /// arrive. The touch pedal belongs to the screen, so it stays as it was.
  List<InputTemporalEvent> reset({required int timestampMs}) {
    _pressedByChannel.clear();
    _sustained.clear();
    _hardwarePedalDown = false;
    return [snapshot(timestampMs: timestampMs)];
  }

  /// A boundary event carrying the whole current state.
  InputTemporalResetEvent snapshot({required int timestampMs}) =>
      InputTemporalResetEvent(
        timestampMs: timestampMs,
        snapshot: InputTemporalSnapshot(
          pressedNoteNumbers: _pressed,
          sustainedNoteNumbers: _sustained,
          pedalDown: _pedalDown,
        ),
      );

  List<InputTemporalEvent> receive(
    MidiSourceMessage source, {
    required int timestampMs,
  }) {
    if (_deviceId == null || source.deviceId != _deviceId) return const [];

    final message = source.message;
    switch (message.type) {
      case MidiMessageType.noteOn:
      case MidiMessageType.noteOff:
        final note = message.note;
        if (note == null || !_isDataByte(note)) return const [];
        final velocity = (message.velocity ?? 0).clamp(0, 127);
        return message.type == MidiMessageType.noteOn && velocity > 0
            ? _press(message.channel, note, velocity, timestampMs)
            : _release(message.channel, note, velocity, timestampMs);

      case MidiMessageType.controlChange:
        if (MidiConstants.endsAllNotes(message.ccNumber)) {
          _pressedByChannel.clear();
          _sustained.clear();
          return [snapshot(timestampMs: timestampMs)];
        }
        if (message.ccNumber == MidiConstants.ccResetAllControllers) {
          return _movePedal(timestampMs, () => _hardwarePedalDown = false);
        }
        final value = message.ccValue;
        if (message.ccNumber != MidiConstants.ccSustainPedal || value == null) {
          return const [];
        }
        return _movePedal(timestampMs, () {
          _hardwarePedalDown = value >= MidiConstants.sustainPedalThreshold;
        });

      case MidiMessageType.programChange:
      case MidiMessageType.pitchBend:
      case MidiMessageType.unknown:
        return const [];
    }
  }

  /// Latches or releases the on-screen pedal.
  ///
  /// While latched it holds through hardware releases. Releasing it lifts the
  /// hardware pedal too, so a tap always clears a pedal reported as down.
  List<InputTemporalEvent> setTouchPedal(
    bool down, {
    required int timestampMs,
  }) => _movePedal(timestampMs, () {
    _touchPedalDown = down;
    if (!down) _hardwarePedalDown = false;
  });

  List<InputTemporalEvent> _press(
    int? channel,
    int note,
    int velocity,
    int timestampMs,
  ) {
    final wasPressed = _pressed.contains(note);
    _pressedByChannel.putIfAbsent(channel, () => {}).add(note);
    _sustained.remove(note);
    if (wasPressed) return const [];
    return [
      InputTemporalNoteOnEvent(
        timestampMs: timestampMs,
        noteNumber: note,
        velocity: velocity,
      ),
    ];
  }

  List<InputTemporalEvent> _release(
    int? channel,
    int note,
    int velocity,
    int timestampMs,
  ) {
    final wasPressed = _pressedByChannel[channel]?.remove(note) ?? false;
    if (!wasPressed || _pressed.contains(note)) return const [];
    if (_pedalDown) _sustained.add(note);
    return [
      InputTemporalNoteOffEvent(
        timestampMs: timestampMs,
        noteNumber: note,
        velocity: velocity,
      ),
    ];
  }

  List<InputTemporalEvent> _movePedal(int timestampMs, void Function() move) {
    final wasDown = _pedalDown;
    move();
    if (_pedalDown == wasDown) return const [];
    if (!_pedalDown) _sustained.clear();
    return [
      InputTemporalPedalEvent(timestampMs: timestampMs, down: _pedalDown),
    ];
  }

  static bool _isDataByte(int value) => value >= 0 && value <= 127;
}
