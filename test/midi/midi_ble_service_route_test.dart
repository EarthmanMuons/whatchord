import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter_midi_command/flutter_midi_command.dart' as fmc;
import 'package:flutter_midi_command_platform_interface/flutter_midi_command_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/features/midi/services/midi_ble_service.dart';

const _id = 'P525-UUID';

/// The operating system's MIDI stack, which lists a bonded device while the
/// system holds a link to it.
class _SystemMidi extends MidiCommandPlatform {
  bool online = false;
  int connects = 0;
  final _device = fmc.MidiDevice(_id, 'P-525', fmc.MidiDeviceType.ble, false);

  void drop() {
    online = false;
    _device.connected = false;
  }

  @override
  Future<List<fmc.MidiDevice>?> get devices async => [if (online) _device];

  @override
  Future<void> connectToDevice(
    fmc.MidiDevice device, {
    List<fmc.MidiPort>? ports,
  }) async {
    connects += 1;
    device.connected = true;
  }

  @override
  void disconnectDevice(fmc.MidiDevice device) => device.connected = false;

  @override
  void teardown() {}

  @override
  Stream<fmc.MidiPacket>? get onMidiDataReceived => const Stream.empty();

  @override
  Stream<MidiSetupChange>? get onMidiSetupChanged => const Stream.empty();
}

/// The plugin's direct Bluetooth transport, which lists a device while it is
/// advertising or linked, and forgets it when the link drops.
class _DirectBluetooth extends Fake implements fmc.MidiBleTransport {
  fmc.MidiDevice? _device;
  int connects = 0;

  void advertise() =>
      _device = fmc.MidiDevice(_id, 'P-525', fmc.MidiDeviceType.ble, false);

  void drop() {
    _device?.connected = false;
    _device = null;
  }

  @override
  Future<List<fmc.MidiDevice>> get devices async => [?_device];

  @override
  fmc.MidiDevice? registerKnownDevice(String id, String name) => null;

  @override
  Future<void> connectToDevice(
    fmc.MidiDevice device, {
    List<fmc.MidiPort>? ports,
    Duration? timeout,
  }) async {
    connects += 1;
    device.connected = true;
  }

  @override
  void disconnectDevice(fmc.MidiDevice device) {}

  @override
  void teardown() {}
}

/// Runs against the real plugin facade, whose memory of how it reached each
/// device is what these tests are about.
void main() {
  late _SystemMidi system;
  late _DirectBluetooth direct;
  late MidiBleService service;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    system = _SystemMidi();
    direct = _DirectBluetooth();
    fmc.MidiCommand.resetForTest();
    fmc.MidiCommand.setPlatformOverride(system);
    final command = fmc.MidiCommand(bleTransport: direct);
    addTearDown(() {
      command.dispose();
      fmc.MidiCommand.resetForTest();
      debugDefaultTargetPlatformOverride = null;
    });
    service = MidiBleService(command);
  });

  test('a device last reached through the system is reached directly when it '
      'comes back advertising', () async {
    system.online = true;
    await service.connect(_id);
    expect(system.connects, 1);

    system.drop();
    service.releaseLostLink(_id);
    direct.advertise();
    await service.connect(_id);

    expect(direct.connects, 1);
    expect(system.connects, 1, reason: 'the system has no link to offer');
  });

  test('a device last reached directly is listed when it comes back through '
      'the system', () async {
    direct.advertise();
    await service.connect(_id);
    expect(direct.connects, 1);

    direct.drop();
    service.releaseLostLink(_id);
    system.online = true;

    expect((await service.devices()).map((d) => d.id), [_id]);
    await service.connect(_id);
    expect(system.connects, 1);
  });
}
