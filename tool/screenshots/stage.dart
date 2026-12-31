// Stages the real app for screenshots: a fake MIDI keyboard plays the notes and
// a finder taps the controls.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/history/history.dart';
import 'package:whatchord_app/features/home/widgets/why_panel.dart';
import 'package:whatchord_app/features/key/key.dart';
import 'package:whatchord_app/features/midi/models/midi_device.dart';
import 'package:whatchord_app/features/midi/models/midi_message.dart';
import 'package:whatchord_app/features/midi/providers/bluetooth_permission_service_provider.dart';
import 'package:whatchord_app/features/midi/providers/midi_ble_service_provider.dart';
import 'package:whatchord_app/features/theory/theory.dart';
import 'package:whatchord_app/main.dart';

import '../../test/midi/fake_midi_ble_service.dart';

const _piano = MidiDevice(
  id: 'piano',
  name: 'Digital Piano',
  transport: MidiTransportType.ble,
  isConnected: false,
);

/// A picture to take. [run] starts on the main page with the piano connected.
class Scene {
  const Scene(this.run, {this.look = AppLook.light, this.landscape = false});

  final Future<void> Function(Stage stage) run;
  final AppLook look;
  final bool landscape;
}

final scenes = <String, Scene>{
  // The stores, in the order they appear there.
  '1-home': Scene((s) async {
    await s.play([62, 65, 69, 72]);
    await s.holdPedal();
  }),
  '2-key': Scene(_key),
  '3-explore-chord': Scene((s) async {
    await s.play([59, 62, 65, 67]);
    await s.tap(byTooltip('Explore chords'));
  }, look: AppLook.dark),
  '4-explore-scale': Scene((s) async {
    await s.play([60, 64, 67]);
    await s.tap(byTooltip('Open scale explorer'));
  }),
  '5-enter-notes': Scene((s) async {
    await s.enterNotes(['B', 'D', 'F', 'A']);
  }, look: AppLook.colorful),
  '6-why': Scene(_why, look: AppLook.colorful),
  '7-landscape': Scene((s) => s.play([55, 59, 62, 65, 68]), landscape: true),

  // The website.
  'whatkey': Scene(_key),
  for (final look in [AppLook.light, AppLook.dark, AppLook.colorful])
    'theme-${look.name}': Scene(
      (s) async {
        await s.play([59, 62, 65, 69]);
        // One of them shows the pedal in use.
        if (look == AppLook.dark) await s.holdPedal();
      },
      look: look,
      landscape: true,
    ),
};

Future<void> _why(Stage s) async {
  await s.play([59, 62, 65, 69]);
  // Tablets show the explanation beside the chord.
  if (find.byType(WhyPanel).evaluate().isEmpty) {
    await s.tap(byTooltip('Why this chord?'));
  }
}

Future<void> _key(Stage s) async {
  s.container.read(keyScreenshotSeedProvider.notifier).toggle();
  await s.tap(byTooltip('Choose a key or detection mode'));
}

/// Finds tooltips that are hidden from screen readers, which
/// [CommonFinders.byTooltip] skips.
Finder byTooltip(String message) => find.byWidgetPredicate(
  (widget) => widget is Tooltip && widget.message == message,
);

class Stage {
  Stage._(this.controller, this.container, this._midi, this.wait);

  final WidgetController controller;
  final ProviderContainer container;
  final FakeMidiBleService _midi;

  /// Lets the app run for a while.
  final Future<void> Function(Duration time) wait;

  static Future<Stage> open(
    WidgetController controller, {
    required AppLook look,
    required Future<void> Function(Duration time) wait,
  }) async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      'onboarding.hasSeenTour': true,
      'app.themeMode': look.name,
    });
    final midi = FakeMidiBleService();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          await SharedPreferences.getInstance(),
        ),
        midiBleServiceProvider.overrideWithValue(midi),
        bluetoothPermissionServiceProvider.overrideWithValue(
          const FakeBluetoothPermissionService(),
        ),
      ],
    );
    return Stage._(controller, container, midi, wait);
  }

  late final Widget app = UncontrolledProviderScope(
    key: ObjectKey(this),
    container: container,
    child: const MyApp(),
  );

  Future<void> connect() async {
    unawaited(connectInstrument(container, _midi, device: _piano));
    await settle();
    _hearCMajor();
    await settle();
  }

  /// Gives automatic key detection something to go on.
  void _hearCMajor() {
    // Detection only runs while something watches it, and the app is not up yet.
    container
      ..listen(keyModeProvider, (_, _) {})
      ..listen(inferredKeyProvider, (_, _) {});
    final history = container.read(chordHistoryProvider.notifier);
    final start = container.read(historyClockProvider)();
    for (final (index, notes) in const [
      [48, 60, 64, 67],
      [53, 60, 65, 69],
      [55, 59, 62, 65],
      [48, 60, 64, 67],
      [50, 60, 65, 69],
      [55, 59, 62, 65],
      [48, 60, 64, 67],
    ].indexed) {
      history.record(
        KeyScreenshotSeedNotifier.chordEvent(
          container.read(chordAnalyzerProvider),
          notes,
          start.add(Duration(milliseconds: index + 1)),
          const Duration(seconds: 1),
        ),
      );
    }
    if (container.read(inferredKeyProvider).claim == null) {
      throw StateError('The staged chords did not settle on a key.');
    }
  }

  Future<void> settle() => wait(const Duration(milliseconds: 1600));

  Future<void> tap(Finder target) async {
    await controller.tap(target.last);
    await settle();
  }

  Future<void> play(List<int> notes) async {
    for (final note in notes) {
      _midi.emitMessage(
        MidiMessage(
          type: MidiMessageType.noteOn,
          channel: 0,
          note: note,
          velocity: 80,
        ),
      );
    }
    await settle();
  }

  /// Holds the piano's sustain pedal down.
  Future<void> holdPedal() async {
    _midi.emitMessage(
      const MidiMessage(
        type: MidiMessageType.controlChange,
        channel: 0,
        ccNumber: 64,
        ccValue: 127,
      ),
    );
    await settle();
  }

  Future<void> enterNotes(List<String> names) async {
    await tap(byTooltip('Enter notes'));
    for (final name in names) {
      await controller.tap(find.text(name).last);
      await wait(const Duration(milliseconds: 200));
    }
    await settle();
  }

  void dispose() {
    container.dispose();
    _midi.dispose();
  }
}
