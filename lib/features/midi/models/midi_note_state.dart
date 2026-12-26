import 'package:flutter/foundation.dart';

import 'package:collection/collection.dart';

/// Tracks MIDI note on/off state and the pedals that hold notes.
///
/// **Terminology**: "MIDI note" refers to note numbers (0-127), not musical
/// note names (C, F#, etc.). Musical spelling is handled by the theory domain.
@immutable
class MidiNoteState {
  final Set<int> pressed; // keys physically down
  final Set<int> sustained; // keys released but held by a pedal

  /// Whether the sustain pedal itself is down. The sostenuto pedal can hold
  /// [sustained] notes without it.
  final bool isPedalDown;

  /// Whether the on-screen pedal is what the user is holding down.
  final bool isTouchPedalDown;

  /// Whether the sostenuto pedal is down, or null until the device uses one.
  final bool? isSostenutoDown;

  const MidiNoteState({
    required this.pressed,
    required this.sustained,
    required this.isPedalDown,
    this.isTouchPedalDown = false,
    this.isSostenutoDown,
  });

  Set<int> get soundingNoteNumbers => {...pressed, ...sustained};

  static const _noteSetEquality = SetEquality<int>();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MidiNoteState &&
          runtimeType == other.runtimeType &&
          isPedalDown == other.isPedalDown &&
          isTouchPedalDown == other.isTouchPedalDown &&
          isSostenutoDown == other.isSostenutoDown &&
          _noteSetEquality.equals(pressed, other.pressed) &&
          _noteSetEquality.equals(sustained, other.sustained);

  @override
  int get hashCode => Object.hash(
    isPedalDown,
    isTouchPedalDown,
    isSostenutoDown,
    _noteSetEquality.hash(pressed),
    _noteSetEquality.hash(sustained),
  );
}
