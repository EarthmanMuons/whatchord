import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/features/input/models/input_temporal_event.dart';
import 'package:whatchord_app/features/midi/domain/midi_input_reducer.dart';
import 'package:whatchord_app/features/midi/models/midi_constants.dart';
import 'package:whatchord_app/features/midi/models/midi_message.dart';
import 'package:whatchord_app/features/midi/models/midi_source_message.dart';

void main() {
  late MidiInputReducer reducer;

  setUp(() {
    reducer = MidiInputReducer()..adopt('piano', timestampMs: 0);
  });

  List<InputTemporalEvent> send(MidiMessage message, {String from = 'piano'}) =>
      reducer.receive(
        MidiSourceMessage(message: message, deviceId: from),
        timestampMs: 0,
      );
  List<InputTemporalEvent> on(
    int note, {
    int? channel,
    String from = 'piano',
  }) => send(
    MidiMessage(
      type: MidiMessageType.noteOn,
      channel: channel,
      note: note,
      velocity: 100,
    ),
    from: from,
  );
  List<InputTemporalEvent> off(
    int note, {
    int? channel,
    String from = 'piano',
  }) => send(
    MidiMessage(
      type: MidiMessageType.noteOff,
      channel: channel,
      note: note,
      velocity: 0,
    ),
    from: from,
  );
  List<InputTemporalEvent> pedal(int value, {int? channel}) => send(
    MidiMessage(
      type: MidiMessageType.controlChange,
      channel: channel,
      ccNumber: MidiConstants.ccSustainPedal,
      ccValue: value,
    ),
  );
  List<InputTemporalEvent> resetControllers() => send(
    const MidiMessage(
      type: MidiMessageType.controlChange,
      ccNumber: MidiConstants.ccResetAllControllers,
      ccValue: 0,
    ),
  );
  void touch(bool down) => reducer.setTouchPedal(down, timestampMs: 0);

  test('a release of a key nobody pressed changes nothing', () {
    pedal(127);
    expect(off(60), isEmpty);
    expect(reducer.state.soundingNoteNumbers, isEmpty);
  });

  test('a pitch held on two channels sounds until both release it', () {
    on(60, channel: 0);
    expect(on(60, channel: 1), isEmpty);
    expect(off(60, channel: 0), isEmpty);
    expect(reducer.state.pressed, {60});
    expect(off(60, channel: 1), hasLength(1));
    expect(reducer.state.soundingNoteNumbers, isEmpty);
  });

  test('a pedal on one channel sustains notes on another', () {
    pedal(127, channel: 0);
    on(60, channel: 1);
    off(60, channel: 1);
    expect(reducer.state.sustained, {60});
  });

  test('input from any other device is ignored', () {
    on(60);
    expect(on(64, from: 'other'), isEmpty);
    expect(off(60, from: 'other'), isEmpty);
    expect(reducer.state.pressed, {60});

    reducer.adopt(null, timestampMs: 0);
    expect(on(60), isEmpty);
    expect(reducer.state.soundingNoteNumbers, isEmpty);
  });

  test('a touch pedal outlasts the hardware pedal and a reset', () {
    pedal(127);
    touch(true);
    expect(pedal(0), isEmpty);
    expect(reducer.state.isPedalDown, isTrue);

    reducer.reset(timestampMs: 0);
    expect(reducer.state.isTouchPedalDown, isTrue);
  });

  test('releasing the touch pedal lifts the hardware pedal too', () {
    pedal(127);
    touch(true);
    touch(false);
    expect(reducer.state.isPedalDown, isFalse);
  });

  test('resetting controllers lifts the pedal but keeps held keys', () {
    pedal(127);
    on(60);
    on(64);
    off(60);

    expect(resetControllers(), [
      isA<InputTemporalPedalEvent>().having((e) => e.down, 'down', isFalse),
    ]);
    expect(reducer.state.isPedalDown, isFalse);
    expect(reducer.state.pressed, {64});
    expect(reducer.state.sustained, isEmpty);
    expect(resetControllers(), isEmpty);
  });

  test('a touch pedal outlasts a controller reset', () {
    pedal(127);
    touch(true);
    on(60);
    off(60);

    expect(resetControllers(), isEmpty);
    expect(reducer.state.isTouchPedalDown, isTrue);
    expect(reducer.state.sustained, {60});
  });

  test('losing the device releases the touch pedal', () {
    touch(true);
    reducer.adopt(null, timestampMs: 0);
    expect(reducer.state.isPedalDown, isFalse);
  });

  test('replaying the events always reproduces the state', () {
    for (var seed = 0; seed < 200; seed++) {
      final random = Random(seed);
      reducer = MidiInputReducer();
      final pressed = <int>{};
      final sustained = <int>{};
      var pedalDown = false;

      void replay(List<InputTemporalEvent> events) {
        for (final event in events) {
          switch (event) {
            case InputTemporalNoteOnEvent(:final noteNumber):
              expect(pressed.add(noteNumber), isTrue, reason: 'seed $seed');
              sustained.remove(noteNumber);
            case InputTemporalNoteOffEvent(:final noteNumber):
              expect(pressed.remove(noteNumber), isTrue, reason: 'seed $seed');
              if (pedalDown) sustained.add(noteNumber);
            case InputTemporalPedalEvent(:final down):
              expect(down, isNot(pedalDown), reason: 'seed $seed');
              pedalDown = down;
              if (!down) sustained.clear();
            case InputTemporalResetEvent(:final snapshot):
              pressed
                ..clear()
                ..addAll(snapshot.pressedNoteNumbers);
              sustained
                ..clear()
                ..addAll(snapshot.sustainedNoteNumbers);
              pedalDown = snapshot.pedalDown;
          }
        }
      }

      for (var step = 0; step < 150; step++) {
        final note = 60 + random.nextInt(4);
        final channel = random.nextInt(3);
        final from = random.nextInt(8) == 0 ? 'other' : 'piano';
        replay(switch (random.nextInt(21)) {
          < 7 => on(note, channel: channel, from: from),
          < 14 => off(note, channel: channel, from: from),
          < 16 => pedal(random.nextInt(128), channel: channel),
          16 => reducer.setTouchPedal(random.nextBool(), timestampMs: 0),
          17 => send(
            const MidiMessage(
              type: MidiMessageType.controlChange,
              ccNumber: MidiConstants.ccAllNotesOff,
              ccValue: 0,
            ),
          ),
          18 => reducer.reset(timestampMs: 0),
          19 => resetControllers(),
          _ => reducer.adopt(
            const ['piano', 'other', null][random.nextInt(3)],
            timestampMs: 0,
          ),
        });
        final state = reducer.state;
        final reason = 'seed $seed step $step';
        expect(pressed, state.pressed, reason: reason);
        expect(sustained, state.sustained, reason: reason);
        expect(pedalDown, state.isPedalDown, reason: reason);
      }
    }
  });
}
