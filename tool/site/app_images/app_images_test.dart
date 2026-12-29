// Renders the website's app images from the real widgets. Run it through
// `mise run site:images`: `flutter test` would draw system-font text as boxes.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/home/home.dart';
import 'package:whatchord_app/features/home/widgets/chord_readout.dart';
import 'package:whatchord_app/features/input/widgets/input_display/input_note_chip.dart';
import 'package:whatchord_app/features/input/widgets/input_display/pedal_indicator.dart';
import 'package:whatchord_app/features/input/widgets/input_display/sostenuto_indicator.dart';
import 'package:whatchord_app/features/key/key.dart';
import 'package:whatchord_app/features/midi/midi.dart';
import 'package:whatchord_app/features/midi/models/midi_device.dart';
import 'package:whatchord_app/features/midi/models/midi_message.dart';
import 'package:whatchord_app/features/midi/providers/bluetooth_permission_service_provider.dart';
import 'package:whatchord_app/features/midi/providers/midi_ble_service_provider.dart';
import 'package:whatchord_app/features/piano/piano.dart';
import 'package:whatchord_app/features/explore/explore.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import '../../../test/midi/fake_midi_ble_service.dart';

const _outDir = String.fromEnvironment('OUT');
const _pixelRatio = 3.0;
const _phone = Size(393, 700);
const _piano = MidiDevice(
  id: 'piano',
  name: 'Digital Piano',
  transport: MidiTransportType.ble,
  isConnected: false,
);
const _keyTooltip = 'Choose a key or detection mode';

/// Finds tooltips that are hidden from screen readers, which
/// [CommonFinders.byTooltip] skips.
Finder _byTooltip(String message) => find.byWidgetPredicate(
  (widget) => widget is Tooltip && widget.message == message,
);

void main() {
  testWidgets('main screen', (tester) async {
    final app = await _App.start(tester);
    await app.show(const HomePage());
    await app.play([59, 62, 65, 69]);

    await app.capture(
      'main-screen',
      find.byType(HomePage),
      // Numbered in the order the article describes them.
      badges: [
        (find.byType(ChordReadout), const Alignment(0.95, -0.2)),
        (_byTooltip('Compare names'), const Alignment(1.15, 0)),
        (_byTooltip('Explore chords'), const Alignment(1.2, 0)),
        (_byTooltip('Why this chord?'), const Alignment(-1.25, 0)),
        (find.byType(PedalIndicator), Alignment.topCenter),
        (find.byType(InputNoteChip).last, Alignment.topRight),
        (_byTooltip('Enter notes'), const Alignment(-1.1, 0)),
        (find.byTooltip(_keyTooltip), const Alignment(1.25, 0)),
        (_byTooltip('Open scale explorer'), const Alignment(-1.15, 0)),
        (find.byType(MidiStatusButton), const Alignment(1.15, 0)),
        (find.byType(ScrollablePianoKeyboard), Alignment.centerLeft),
      ],
    );
    await app.capture('enter-notes', _byTooltip('Enter notes'), radius: 10);
    await app.capture('share', find.byTooltip('Share chord'), radius: 24);
    await app.capture('settings', find.byTooltip('Settings'), radius: 24);
    await app.captureMark('pedal-up', find.byType(PedalIndicator));
    await app.capture(
      'note-held',
      find.byType(InputNoteChip).first,
      margin: 5,
      radius: 10,
    );

    app.pedal(down: true);
    await app.release([59, 62, 65, 69]);
    await app.captureMark('pedal-down', find.byType(PedalIndicator));
    await app.capture(
      'note-sustained',
      find.byType(InputNoteChip).first,
      margin: 5,
      radius: 10,
    );

    app.pedal(down: false);
    app.sostenuto(down: true);
    await app.settle();
    await app.captureMark('sostenuto-down', find.byType(SostenutoIndicator));
    app.sostenuto(down: false);
    await app.settle();
    await app.captureMark('sostenuto-up', find.byType(SostenutoIndicator));
    await app.close();
  });

  testWidgets('why this chord', (tester) async {
    final app = await _App.start(tester);
    await app.show(const HomePage());
    await app.play([59, 62, 65, 69]);
    await tester.tap(_byTooltip('Compare names'));
    await app.settle();
    await app.capture('why-this-chord', find.byType(BottomSheet), radius: 28);
    await app.close();
  });

  testWidgets('rootless chord', (tester) async {
    final app = await _App.start(tester);
    unawaited(
      app.container
          .read(playingContextProvider.notifier)
          .setContext(PlayingContext.ensemble),
    );
    await app.show(const HomePage());
    await app.play([64, 67, 71, 74]);
    await app.capture(
      'key-ensemble',
      find.byTooltip('Ensemble mode'),
      radius: 8,
    );
    await app.capture(
      'keyboard-rootless',
      find.byType(ScrollablePianoKeyboard),
    );
    await app.close();
  });

  testWidgets('chord keyboard', (tester) async {
    final app = await _App.start(tester);
    await app.show(const HomePage());
    await app.play([60, 64, 67]);
    await tester.tap(_byTooltip('Explore chords'));
    await app.settle();
    await app.release([60, 64, 67]);
    await app.play([60, 64, 69]);
    await app.capture('keyboard-chord', find.byType(ScrollablePianoKeyboard));
    await app.close();
  });

  testWidgets('scale keyboard', (tester) async {
    final app = await _App.start(tester);
    await app.show(const ExplorePage(initialTab: ExploreTab.scale));
    // Clears the tonic chord, which starts out highlighted.
    await tester.tap(find.bySemanticsLabel(RegExp('^Scale degree I, ')));
    await app.settle();
    await app.capture('keyboard-scale', find.byType(ScrollablePianoKeyboard));
    await app.close();
  });

  testWidgets('key detection', (tester) async {
    final app = await _App.start(tester);
    await app.show(const KeyPage());
    app.container.read(keyScreenshotSeedProvider.notifier).toggle();
    await app.settle();
    await app.capture('key-wheel', find.byType(KeyPosteriorWheel), radius: 999);
    await app.close();
  });

  const tonality = Tonality(Tonic.g, TonalityMode.major);
  for (final (name, auto, dimmed) in [
    ('key-manual', false, false),
    ('key-auto', true, false),
    ('key-faded', true, true),
  ]) {
    testWidgets(name, (tester) async {
      final app = await _App.start(tester);
      await app.show(
        TonalityBarView(
          height: kToolbarHeight,
          tonality: tonality,
          autoKey: auto,
          autoKeyTonality: tonality,
          autoKeyUncertain: dimmed,
          scaleDegreeAnalysis: null,
          onOpenPicker: () {},
        ),
      );
      await app.capture(name, find.byTooltip(_keyTooltip), radius: 8);
      await app.close();
    });
  }

  const connected = MidiConnectionPhase.connected;
  for (final (name, phase, title, transport) in [
    ('midi-bluetooth', connected, 'Digital Piano', MidiTransportType.ble),
    ('midi-usb', connected, 'Digital Piano', MidiTransportType.usb),
    ('midi-wifi', connected, 'Digital Piano', MidiTransportType.network),
    ('midi-connecting', MidiConnectionPhase.connecting, 'Connecting…', null),
    ('midi-off', MidiConnectionPhase.idle, 'Not connected', null),
    (
      'midi-attention',
      MidiConnectionPhase.bluetoothUnavailable,
      'Bluetooth is off',
      null,
    ),
  ]) {
    testWidgets(name, (tester) async {
      final app = await _App.start(
        tester,
        status: MidiConnectionStatus(
          phase: phase,
          title: title,
          deviceTransport: transport,
        ),
      );
      await app.show(Center(child: MidiStatusButton(onPressed: () {})));
      final pill = find.descendant(
        of: find.byType(MidiStatusButton),
        matching: find.byType(Material),
      );
      await app.capture(name, pill, radius: 18);
      await app.close();
    });
  }
}

/// The app at a phone size in the light theme, played through a fake keyboard.
class _App {
  _App._(this.tester, this.container, this._midi);

  final WidgetTester tester;
  final ProviderContainer container;
  final FakeMidiBleService _midi;
  final _boundary = GlobalKey();

  static Future<_App> start(
    WidgetTester tester, {
    MidiConnectionStatus? status,
  }) async {
    debugDisableShadows = false;
    silenceDebugPrint();
    tester.view
      ..devicePixelRatio = _pixelRatio
      ..physicalSize = _phone * _pixelRatio;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('wakelock_plus_macos'),
      (_) async => null,
    );

    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({'onboarding.hasSeenTour': true});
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
        if (status != null)
          midiConnectionStatusProvider.overrideWithValue(status),
      ],
    );
    final app = _App._(tester, container, midi);
    if (status == null) {
      unawaited(connectInstrument(container, midi, device: _piano));
      await app.settle();
    }
    return app;
  }

  Future<void> show(Widget page) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: _boundary,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(palette: AppPalette.blue, look: AppLook.light),
            builder: (_, child) => MotionScope(child: child!),
            home: Material(child: page),
          ),
        ),
      ),
    );
    await settle();
  }

  Future<void> play(List<int> notes) => _notes(MidiMessageType.noteOn, notes);

  Future<void> release(List<int> notes) =>
      _notes(MidiMessageType.noteOff, notes);

  Future<void> _notes(MidiMessageType type, List<int> notes) async {
    for (final note in notes) {
      _midi.emitMessage(
        MidiMessage(
          type: type,
          channel: 0,
          note: note,
          velocity: type == MidiMessageType.noteOn ? 80 : 0,
        ),
      );
    }
    await settle();
  }

  void pedal({required bool down}) => _controller(64, down: down);

  void sostenuto({required bool down}) => _controller(66, down: down);

  void _controller(int number, {required bool down}) => _midi.emitMessage(
    MidiMessage(
      type: MidiMessageType.controlChange,
      channel: 0,
      ccNumber: number,
      ccValue: down ? 127 : 0,
    ),
  );

  /// Pumps a fixed time: the connecting spinner never settles. Real async gaps
  /// let SVGs decode.
  Future<void> settle() async {
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Saves a pedal mark in a square, so every mark appears at the same scale.
  Future<void> captureMark(String name, Finder indicator) => capture(
    name,
    find.descendant(of: indicator, matching: find.byType(SvgPicture)),
    size: const Size.square(48),
    radius: 10,
  );

  /// Saves the area [target] covers plus [margin], or [size] around its center, clipped to corners of [radius], with
  /// [badges] numbered in order.
  Future<void> capture(
    String name,
    Finder target, {
    double margin = 0,
    Size? size,
    double radius = 0,
    List<(Finder, Alignment)> badges = const [],
  }) async {
    final rect = tester.getRect(target);
    final area = size == null
        ? rect.inflate(margin)
        : Rect.fromCenter(
            center: rect.center,
            width: size.width,
            height: size.height,
          );
    final centers = [
      for (final (finder, alignment) in badges)
        alignment.withinRect(tester.getRect(finder)) - area.topLeft,
    ];
    final boundary =
        _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;

    await tester.runAsync(() async {
      final screen = await boundary.toImage(pixelRatio: _pixelRatio);
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..scale(_pixelRatio)
        ..clipRRect(
          RRect.fromRectAndRadius(
            Offset.zero & area.size,
            Radius.circular(radius),
          ),
        );
      canvas.drawImageRect(
        screen,
        Rect.fromLTWH(
          area.left * _pixelRatio,
          area.top * _pixelRatio,
          area.width * _pixelRatio,
          area.height * _pixelRatio,
        ),
        Offset.zero & area.size,
        Paint(),
      );
      for (final (i, center) in centers.indexed) {
        _paintBadge(canvas, area.size, center, '${i + 1}');
      }
      final image = await recorder.endRecording().toImage(
        (area.width * _pixelRatio).round(),
        (area.height * _pixelRatio).round(),
      );
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_outDir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    _midi.dispose();
    await tester.pump(const Duration(seconds: 5));
    debugDisableShadows = true;
  }
}

void _paintBadge(Canvas canvas, Size bounds, Offset center, String number) {
  const radius = 11.0;
  final at = Offset(
    center.dx.clamp(radius + 3, bounds.width - radius - 3),
    center.dy.clamp(radius + 3, bounds.height - radius - 3),
  );
  canvas
    ..drawCircle(at, radius + 2, Paint()..color = const Color(0xFF0D0D13))
    ..drawCircle(at, radius, Paint()..color = const Color(0xFFFFD166));
  final text = TextPainter(
    text: TextSpan(
      text: number,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: Color(0xFF0D0D13),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  text.paint(canvas, at - text.size.center(Offset.zero));
}
