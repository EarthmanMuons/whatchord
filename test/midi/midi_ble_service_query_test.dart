import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart' as fmc;
import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/features/midi/services/midi_ble_service.dart';

class _UnresponsiveMidiCommand extends Fake implements fmc.MidiCommand {
  @override
  Future<List<fmc.MidiDevice>?> get devices =>
      Completer<List<fmc.MidiDevice>?>().future;
}

void main() {
  test('an unanswered device query is not reported as disconnected', () {
    fakeAsync((async) {
      final service = MidiBleService(_UnresponsiveMidiCommand());
      Object? error;
      bool? connected;
      unawaited(
        service
            .isConnected('aaa')
            .then((value) => connected = value)
            .catchError((Object e) {
              error = e;
              return false;
            }),
      );
      async.elapse(const Duration(seconds: 3));
      expect(connected, isNull);
      expect(error, isA<TimeoutException>());
    });
  });
}
