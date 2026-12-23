import 'package:flutter/foundation.dart';

import 'package:collection/collection.dart';

/// Tracks MIDI note on/off state and sustain pedal.
///
/// **Terminology**: "MIDI note" refers to note numbers (0-127), not musical
/// note names (C, F#, etc.). Musical spelling is handled by the theory domain.
@immutable
class MidiNoteState {
  final Set<int> pressed; // keys physically down
  final Set<int> sustained; // keys released while pedal down
  final bool isPedalDown;

  /// Whether the on-screen pedal is what the user is holding down.
  final bool isTouchPedalDown;

  const MidiNoteState({
    required this.pressed,
    required this.sustained,
    required this.isPedalDown,
    this.isTouchPedalDown = false,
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
          _noteSetEquality.equals(pressed, other.pressed) &&
          _noteSetEquality.equals(sustained, other.sustained);

  @override
  int get hashCode => Object.hash(
    isPedalDown,
    isTouchPedalDown,
    _noteSetEquality.hash(pressed),
    _noteSetEquality.hash(sustained),
  );
}
