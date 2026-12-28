import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/audio/audio.dart';
import 'package:whatchord_app/features/chords/chords.dart';
import 'package:whatchord_app/features/home/home.dart';
import 'package:whatchord_app/features/key/key.dart';
import 'package:whatchord_app/features/midi/midi.dart';
import 'package:whatchord_app/features/midi/providers/bluetooth_permission_service_provider.dart';
import 'package:whatchord_app/features/midi/providers/midi_ble_service_provider.dart';
import 'package:whatchord_app/features/midi/providers/midi_preferences_notifier.dart';
import 'package:whatchord_app/features/onboarding/onboarding.dart';
import 'package:whatchord_app/features/piano/piano.dart';
import 'package:whatchord_app/features/scales/scales.dart';
import 'package:whatchord_app/features/settings/services/settings_reset_service.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import '../midi/fake_midi_ble_service.dart';

/// Every setting as an installed copy has it saved, none at its default.
const _saved = <String, Object>{
  'app.themeMode': 'dark',
  'app.palette': 'teal',
  'theory.chordNotationStyle': 'symbolic',
  'theory.noteNameSystem': 'fixedDo',
  'theory.playingContext': 'ensemble',
  'theory.selectedTonality': 'F#|minor',
  'explore.showChordMemberDegrees': true,
  'explore_scales.showScaleDegrees': true,
  'key.autoModeEnabled': true,
  'key.behavior': 'reactive',
  'audio.monitor.mode': 'midiOut',
  'audio.monitor.internalVolume': 0.25,
  'audio.monitor.midiOutVolume': 0.75,
  'audio.monitor.muted': true,
  'piano.widthScale': 1.5,
  'piano.heightScale': 2.0,
  'midi.lastConnectedDeviceId': 'aaa',
  'midi.lastConnectedAtMs': 1000,
  'midi.autoReconnect': false,
  'onboarding.hasSeenTour': true,
  'home.whyPanelOpen': false,
};

Map<String, Object?> _settingsIn(ProviderContainer container) {
  final audio = container.read(audioMonitorSettingsNotifier);
  final piano = container.read(pianoViewSettingsProvider);
  final midi = container.read(midiPreferencesProvider);
  return {
    'theme': container.read(appThemeModeProvider),
    'palette': container.read(appPaletteProvider),
    'notation': container.read(chordNotationStyleProvider),
    'noteNames': container.read(noteNameSystemProvider),
    'playingContext': container.read(playingContextProvider),
    'tonality': container.read(selectedTonalityProvider),
    'chordDegrees': container.read(exploreChordMemberDegreesProvider),
    'scaleDegrees': container.read(showScaleDegreesProvider),
    'keyMode': container.read(keyModeProvider),
    'keyBehavior': container.read(keyBehaviorProvider),
    'audioMode': audio.mode,
    'internalVolume': audio.internalVolume,
    'midiOutVolume': audio.midiOutVolume,
    'muted': audio.muted,
    'widthScale': piano.widthScale,
    'heightScale': piano.heightScale,
    'deviceId': midi.lastConnectedDeviceId,
    'connectedAt': midi.lastConnectedAtMs,
    'autoReconnect': midi.autoReconnect,
    'hasSeenTour': container.read(guideSeenProvider),
    'whyPanelOpen': container.read(whyPanelOpenProvider),
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(ProviderContainer, SharedPreferences)> containerWith(
    Map<String, Object> stored,
  ) async {
    SharedPreferences.setMockInitialValues(stored);
    final prefs = await SharedPreferences.getInstance();
    final ble = FakeMidiBleService();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        midiBleServiceProvider.overrideWithValue(ble),
        bluetoothPermissionServiceProvider.overrideWithValue(
          FakeBluetoothPermissionService(),
        ),
      ],
    );
    addTearDown(container.dispose);
    return (container, prefs);
  }

  test('settings saved by earlier versions still load', () async {
    final (container, _) = await containerWith(_saved);

    expect(_settingsIn(container), {
      'theme': ThemeMode.dark,
      'palette': AppPalette.teal,
      'notation': ChordNotationStyle.symbolic,
      'noteNames': NoteNameSystem.fixedDo,
      'playingContext': PlayingContext.ensemble,
      'tonality': const Tonality(Tonic.fSharp, TonalityMode.minor),
      'chordDegrees': true,
      'scaleDegrees': true,
      'keyMode': KeyMode.auto,
      'keyBehavior': KeyBehavior.reactive,
      'audioMode': AudioMonitorMode.midiOut,
      'internalVolume': 0.25,
      'midiOutVolume': 0.75,
      'muted': true,
      'widthScale': 1.5,
      'heightScale': 2.0,
      'deviceId': 'aaa',
      'connectedAt': 1000,
      'autoReconnect': false,
      'hasSeenTour': true,
      'whyPanelOpen': false,
    });
  });

  test('the names choices are saved under do not change', () {
    List<String> names(List<Enum> values) => [for (final v in values) v.name];

    expect(names(ThemeMode.values), ['system', 'light', 'dark']);
    expect(names(AppPalette.values), [
      'blue',
      'teal',
      'green',
      'orange',
      'pink',
      'purple',
      'neutral',
    ]);
    expect(names(ChordNotationStyle.values), ['symbolic', 'textual']);
    expect(names(NoteNameSystem.values), [
      'international',
      'german',
      'fixedDo',
    ]);
    expect(names(TonalityMode.values), ['major', 'minor']);
    expect(names(PlayingContext.values), ['solo', 'ensemble']);
    expect(names(KeyBehavior.values), ['stable', 'balanced', 'reactive']);
    expect(names(AudioMonitorMode.values), ['internal', 'midiOut']);
  });

  test('an unknown saved choice falls back to the default', () async {
    final (container, _) = await containerWith({
      for (final MapEntry(:key, :value) in _saved.entries)
        if (value is String) key: 'unknown',
    });
    final (fresh, _) = await containerWith({});

    expect(
      _settingsIn(container)..remove('deviceId'),
      _settingsIn(fresh)..remove('deviceId'),
    );
  });

  test('reset returns every setting to its default', () async {
    silenceDebugPrint();
    final (fresh, _) = await containerWith({});
    final defaults = _settingsIn(fresh);

    final (container, prefs) = await containerWith(_saved);
    final before = _settingsIn(container);
    for (final name in defaults.keys) {
      expect(before[name], isNot(defaults[name]), reason: name);
    }

    await container.read(settingsResetProvider).resetAllToDefaults();
    await pumpEventQueue();

    expect(_settingsIn(container), defaults);
    expect(prefs.getKeys(), isEmpty);
  });
}
