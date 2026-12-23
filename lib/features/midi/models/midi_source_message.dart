import 'package:flutter/foundation.dart';

import 'midi_message.dart';

/// A MIDI message and the device that sent it.
///
/// The plugin merges every live link into one stream, so the id is the only
/// way to tell the connected device from a stale or unrelated one.
@immutable
class MidiSourceMessage {
  final MidiMessage message;
  final String deviceId;

  const MidiSourceMessage({required this.message, required this.deviceId});

  @override
  String toString() => '$message from $deviceId';
}
