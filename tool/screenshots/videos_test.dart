// Films the website's videos by stepping the app one frame at a time, so they
// stay smooth however long a frame takes to draw. Run by capture.mjs, which
// supplies the status bars.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';

import '../../test/midi/fake_midi_ble_service.dart';
import 'stage.dart';

const _outDir = String.fromEnvironment('OUT');
const _phone = Size(440, 956);
const _safeArea = (top: 62.0, bottom: 34.0);
const _pixelRatio = 1.5;
const _frame = Duration(microseconds: 1000000 ~/ 60);

void main() {
  _film(
    'real_time',
    AppLook.dark,
    (stage) async {
      await stage.play([62, 65, 69, 72]);
    },
    (stage, film) async {
      await film.hold(1400);
      var held = [62, 65, 69, 72];
      for (final next in [
        [59, 62, 65, 67],
        [60, 64, 67, 71],
        [62, 65, 69, 72],
      ]) {
        stage.release(held);
        // Rolled from the bass up, a little unevenly, as a hand would.
        for (final (i, note) in next.indexed) {
          stage.press([note]);
          if (i < 3) await film.hold(const [100, 85, 110][i]);
        }
        held = next;
        // The last chord is the first, so the video loops through it.
        await film.hold(next.first == 62 ? 600 : 1700);
      }
    },
  );

  _film(
    'explore_modes',
    AppLook.light,
    (stage) async {
      await exploreMinorSeventh(stage);
    },
    (stage, film) async {
      await film.hold(900);
      await film.slide(['Minor', 'Major', 'Aug', 'Sus2', 'Minor']);
      await film.hold(700);
      await film.tap(find.text('Scale').first);
      await film.hold(1100);
      await film.tap(find.bySemanticsLabel(RegExp('^Scale degree iv')).first);
      await film.hold(1100);
      await film.tap(
        find.bySemanticsLabel(RegExp('^Scale degree i[,7 ]')).first,
      );
      await film.hold(900);
      await film.tap(find.text('Chord').first);
      await film.hold(700);
    },
  );
}

void _film(
  String name,
  AppLook look,
  Future<void> Function(Stage stage) prepare,
  Future<void> Function(Stage stage, _Film film) action,
) {
  testWidgets(name, (tester) async {
    silenceDebugPrint();
    debugDisableShadows = false;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final safeArea = FakeViewPadding(
      top: _safeArea.top * _pixelRatio,
      bottom: _safeArea.bottom * _pixelRatio,
    );
    tester.view
      ..devicePixelRatio = _pixelRatio
      ..physicalSize = _phone * _pixelRatio
      ..padding = safeArea
      ..viewPadding = safeArea;
    addTearDown(tester.view.reset);
    for (final channel in [
      'wakelock_plus_macos',
      'com.llfbandit.app_links/messages',
      'com.llfbandit.app_links/events',
    ]) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel(channel),
        (_) async => null,
      );
    }

    final stage = await Stage.open(
      tester,
      look: look,
      wait: (time) async {
        for (var passed = Duration.zero; passed < time; passed += _frame * 3) {
          // Pictures only load in real time.
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pump(_frame * 3);
        }
      },
    );
    await stage.connect();
    final boundary = GlobalKey();
    final finger = ValueNotifier<Offset?>(null);
    addTearDown(finger.dispose);
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: Stack(
          textDirection: TextDirection.ltr,
          fit: StackFit.expand,
          children: [
            stage.app,
            _Finger(position: finger),
          ],
        ),
      ),
    );
    await stage.settle();
    await prepare(stage);

    final film = await _Film.start(tester, finger, boundary, name, look);
    await action(stage, film);
    await film.finish();

    await tester.pumpWidget(const SizedBox());
    stage.dispose();
    await tester.pump(const Duration(seconds: 10));
    debugDefaultTargetPlatformOverride = null;
    debugDisableShadows = true;
  });
}

class _Film {
  _Film._(this._tester, this._finger, this._boundary, this._encoder);

  final WidgetTester _tester;
  final ValueNotifier<Offset?> _finger;
  final GlobalKey _boundary;
  final Process _encoder;

  static Future<_Film> start(
    WidgetTester tester,
    ValueNotifier<Offset?> finger,
    GlobalKey boundary,
    String name,
    AppLook look,
  ) async {
    final size = _phone * _pixelRatio;
    final encoder = await tester.runAsync(
      () => Process.start('ffmpeg', [
        ...['-v', 'error', '-y'],
        ...['-f', 'rawvideo', '-pix_fmt', 'rgba', '-r', '60'],
        ...['-s', '${size.width.round()}x${size.height.round()}', '-i', '-'],
        ...['-i', '$_outDir/status-${look.name}.png'],
        ...['-filter_complex', 'overlay=0:0,format=yuv420p'],
        ...['-c:v', 'libx264', '-preset', 'slow', '-crf', '20'],
        ...['-movflags', '+faststart', '$_outDir/$name.mp4'],
      ]),
    );
    return _Film._(tester, finger, boundary, encoder!);
  }

  Future<void> hold(int milliseconds) async {
    for (var i = 0; i < milliseconds * 60 / 1000; i++) {
      await _tester.pump(_frame);
      final page =
          _boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      await _tester.runAsync(() async {
        final image = await page.toImage(pixelRatio: _pixelRatio);
        final pixels = await image.toByteData();
        image.dispose();
        _encoder.stdin.add(pixels!.buffer.asUint8List());
        await _encoder.stdin.flush();
      });
    }
  }

  Future<void> tap(Finder target) async {
    final at = _tester.getCenter(target);
    _finger.value = at;
    await hold(180);
    final touch = await _tester.startGesture(at);
    await hold(90);
    await touch.up();
    await hold(120);
    _finger.value = null;
  }

  /// Presses the first option and slides across the rest.
  Future<void> slide(List<String> options) async {
    Offset center(String option) => _tester.getCenter(find.text(option).last);
    var at = center(options.first);
    _finger.value = at;
    await hold(250);
    final touch = await _tester.startGesture(at);
    for (final option in options.skip(1)) {
      final from = at;
      final to = center(option);
      const steps = 20;
      for (var i = 1; i <= steps; i++) {
        at = Offset.lerp(from, to, Curves.easeInOut.transform(i / steps))!;
        await touch.moveTo(at);
        _finger.value = at;
        await hold(16);
      }
      await hold(420);
    }
    await touch.up();
    await hold(150);
    _finger.value = null;
  }

  Future<void> finish() async {
    final code = await _tester.runAsync(() async {
      await _encoder.stdin.close();
      return _encoder.exitCode;
    });
    expect(code, 0);
  }
}

/// Where the finger touches the screen.
class _Finger extends StatelessWidget {
  const _Finger({required this.position});

  static const _size = 44.0;

  final ValueNotifier<Offset?> position;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ValueListenableBuilder(
      valueListenable: position,
      builder: (_, at, _) => Stack(
        textDirection: TextDirection.ltr,
        children: [
          if (at != null)
            Positioned(
              left: at.dx - _size / 2,
              top: at.dy - _size / 2,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x40404858),
                  border: Border.fromBorderSide(
                    BorderSide(color: Color(0x99FFFFFF), width: 2),
                  ),
                ),
                child: SizedBox.square(dimension: _size),
              ),
            ),
        ],
      ),
    ),
  );
}
