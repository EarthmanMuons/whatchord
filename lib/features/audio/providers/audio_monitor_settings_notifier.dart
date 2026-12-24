import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/core/persistence/settings_store.dart';
import 'package:whatchord_app/core/providers/settings_store_provider.dart';

import '../models/audio_monitor_mode.dart';
import '../models/audio_monitor_settings.dart';
import '../persistence/audio_preferences_keys.dart';

final audioMonitorSettingsNotifier =
    NotifierProvider<AudioMonitorSettingsNotifier, AudioMonitorSettings>(
      AudioMonitorSettingsNotifier.new,
    );

final audioMonitorActiveProvider = Provider<bool>((ref) {
  return ref.watch(audioMonitorSettingsNotifier.select((s) => s.isActive));
});

final audioMonitorVolumeProvider = Provider<double>((ref) {
  return ref.watch(audioMonitorSettingsNotifier.select((s) => s.volume));
});

class AudioMonitorSettingsNotifier extends Notifier<AudioMonitorSettings> {
  @override
  AudioMonitorSettings build() {
    final store = ref.watch(settingsStoreProvider);
    final defaults = const AudioMonitorSettings.defaults();

    final (mode, muted) = _readModeAndMuted(store, defaults);
    final internalVolume =
        (store.getDouble(AudioPreferencesKeys.monitorInternalVolume) ??
                defaults.internalVolume)
            .clamp(0.0, 1.0);
    final midiOutVolume =
        (store.getDouble(AudioPreferencesKeys.monitorMidiOutVolume) ??
                defaults.midiOutVolume)
            .clamp(0.0, 1.0);

    return AudioMonitorSettings(
      mode: mode,
      internalVolume: internalVolume,
      midiOutVolume: midiOutVolume,
      muted: muted,
    );
  }

  /// Resolves the output mode and muted state, migrating the legacy on/off
  /// flag. Mute is the off switch, so a prior disabled monitor maps to muted.
  (AudioMonitorMode, bool) _readModeAndMuted(
    SettingsStore store,
    AudioMonitorSettings defaults,
  ) {
    final storedMuted =
        store.getBool(AudioPreferencesKeys.monitorMuted) ?? defaults.muted;

    if (store.getString(AudioPreferencesKeys.monitorMode) != null) {
      final mode = store.getEnum(
        AudioPreferencesKeys.monitorMode,
        AudioMonitorMode.values,
      );
      return (mode ?? AudioMonitorMode.internal, storedMuted);
    }

    final legacyEnabled = store.getBool(AudioPreferencesKeys.monitorEnabled);
    if (legacyEnabled == false) {
      return (AudioMonitorMode.internal, true);
    }
    return (defaults.mode, storedMuted);
  }

  Future<void> setMode(AudioMonitorMode mode) async {
    final store = ref.read(settingsStoreProvider);

    state = state.copyWith(mode: mode);
    await store.setEnum(AudioPreferencesKeys.monitorMode, mode);
  }

  /// Sets the volume for the currently selected output, persisting each output's
  /// level independently.
  Future<void> setVolume(double volume) async {
    final store = ref.read(settingsStoreProvider);
    final clamped = volume.clamp(0.0, 1.0);

    switch (state.mode) {
      case AudioMonitorMode.internal:
        state = state.copyWith(internalVolume: clamped);
        await store.setDouble(
          AudioPreferencesKeys.monitorInternalVolume,
          clamped,
        );
      case AudioMonitorMode.midiOut:
        state = state.copyWith(midiOutVolume: clamped);
        await store.setDouble(
          AudioPreferencesKeys.monitorMidiOutVolume,
          clamped,
        );
    }
  }

  Future<void> setMuted(bool muted) async {
    final store = ref.read(settingsStoreProvider);

    state = state.copyWith(muted: muted);
    await store.setBool(AudioPreferencesKeys.monitorMuted, muted);
  }
}
