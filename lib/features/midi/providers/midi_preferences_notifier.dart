import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/core/providers/settings_store_provider.dart';

import '../models/midi_device.dart';
import '../models/midi_preferences.dart';
import '../persistence/midi_preferences_keys.dart';

final midiPreferencesProvider =
    NotifierProvider<MidiPreferencesNotifier, MidiPreferences>(
      MidiPreferencesNotifier.new,
    );

/// Last connected device (may be null).
final lastConnectedMidiDeviceProvider = Provider<MidiDevice?>((ref) {
  return ref.watch(
    midiPreferencesProvider.select((p) => p.lastConnectedDevice),
  );
});

/// Last connected device id (may be null/empty).
final lastConnectedMidiDeviceIdProvider = Provider<String?>((ref) {
  return ref.watch(
    midiPreferencesProvider.select((p) => p.lastConnectedDeviceId),
  );
});

/// Whether a non-empty last-connected device id is stored.
final hasLastConnectedMidiDeviceProvider = Provider<bool>((ref) {
  final id = ref.watch(lastConnectedMidiDeviceIdProvider);
  return id != null && id.trim().isNotEmpty;
});

class MidiPreferencesNotifier extends Notifier<MidiPreferences> {
  @override
  MidiPreferences build() {
    final store = ref.watch(settingsStoreProvider);

    final lastConnectedDeviceId = store.getString(
      MidiPreferencesKeys.lastConnectedDeviceId,
    );
    final lastConnectedDevice = _readLastConnectedDevice(
      store.getString(MidiPreferencesKeys.lastConnectedDeviceJson),
    );
    final lastConnectedAtMs = store.getInt(
      MidiPreferencesKeys.lastConnectedAtMs,
    );
    final autoReconnect =
        store.getBool(MidiPreferencesKeys.autoReconnect) ?? true;

    return MidiPreferences(
      lastConnectedDeviceId: lastConnectedDeviceId,
      lastConnectedDevice: lastConnectedDevice,
      lastConnectedAtMs: lastConnectedAtMs,
      autoReconnect: autoReconnect,
    );
  }

  Future<void> setLastConnectedDevice(MidiDevice device) async {
    final store = ref.read(settingsStoreProvider);

    // Persist a stable representation (don’t persist a stale isConnected flag).
    final toStore = device.copyWith(isConnected: false);
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    // Update in-memory FIRST (reactive UI), then write-through.
    state = state.copyWith(
      lastConnectedDeviceId: toStore.id,
      lastConnectedDevice: toStore,
      lastConnectedAtMs: nowMs,
    );

    await store.setString(
      MidiPreferencesKeys.lastConnectedDeviceId,
      toStore.id,
    );
    await store.setString(
      MidiPreferencesKeys.lastConnectedDeviceJson,
      jsonEncode(toStore.toJson()),
    );
    await store.setInt(MidiPreferencesKeys.lastConnectedAtMs, nowMs);
  }

  Future<void> clearLastConnectedDevice() async {
    final store = ref.read(settingsStoreProvider);

    state = state.copyWith(clearLastConnectedDevice: true);

    await store.remove(MidiPreferencesKeys.lastConnectedDeviceId);
    await store.remove(MidiPreferencesKeys.lastConnectedDeviceJson);
    await store.remove(MidiPreferencesKeys.lastConnectedAtMs);
  }

  Future<void> setAutoReconnect(bool enabled) async {
    final store = ref.read(settingsStoreProvider);

    state = state.copyWith(autoReconnect: enabled);
    await store.setBool(MidiPreferencesKeys.autoReconnect, enabled);
  }

  MidiDevice? _readLastConnectedDevice(String? json) {
    if (json == null) return null;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return MidiDevice.fromJson(map);
    } catch (e) {
      if (!kReleaseMode) {
        debugPrint('Error decoding last connected MIDI device: $e');
      }
      return null;
    }
  }
}
