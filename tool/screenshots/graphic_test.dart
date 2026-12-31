// Draws Google Play's feature graphic and the website's link preview with the
// app's own lettering and piano. Run by capture.mjs.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/piano/widgets/piano_keyboard/piano_keyboard.dart';
import 'package:whatchord_app/features/theory/theory.dart';

const _outDir = String.fromEnvironment('OUT');

void main() {
  // Google Play takes no other size.
  _draw(
    'feature-graphic',
    const Size(1024, 500),
    AppLook.colorful,
    const _Graphic(),
  );

  _draw(
    'homepage_social',
    const Size(1200, 630),
    AppLook.dark,
    const _Preview(),
  );
}

void _draw(String name, Size size, AppLook look, Widget picture) {
  testWidgets(name, (tester) async {
    debugDisableShadows = false;
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);

    final boundary = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(palette: AppPalette.blue, look: look),
        home: RepaintBoundary(
          key: boundary,
          child: Material(child: picture),
        ),
      ),
    );
    // Pictures only load in real time.
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    await tester.runAsync(() async {
      final page =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await page.toImage();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      File('$_outDir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    debugDisableShadows = true;
  });
}

/// A link preview laid out like the top of the website's home page. The words
/// stay large because most apps show these small.
class _Preview extends StatelessWidget {
  const _Preview();

  static const _margin = 64.0;
  static const _pianoHeight = 190.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme.titleLarge!
        .copyWith(color: colors.onSurface, height: 1.15);
    return ColoredBox(
      color: colors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: _margin),
              child: Row(
                children: [
                  Expanded(
                    flex: 11,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 236,
                          child: const ChordSymbolText(
                            parts: ChordSymbolDisplayParts(
                              root: 'B♭',
                              quality: 'm7',
                              bass: null,
                            ),
                            maxSize: 250,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'B♭ minor seventh',
                          style: text.copyWith(fontSize: 34),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 48),
                  Expanded(
                    flex: 10,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            DecoratedBox(
                              // Shows through the keys cut out of the logo.
                              decoration: const ShapeDecoration(
                                shape: CircleBorder(
                                  side: BorderSide(
                                    color: Color(0xFF3C6090),
                                    width: 4,
                                  ),
                                ),
                                color: Colors.white,
                              ),
                              child: SvgPicture.asset(
                                'assets/logos/whatchord_logo_circle.svg',
                                width: 60,
                                colorFilter: const ColorFilter.mode(
                                  Color(0xFF3C6090),
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                            const SizedBox(width: 18),
                            Text.rich(
                              const TextSpan(
                                text: 'What',
                                children: [
                                  TextSpan(
                                    text: 'Chord',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              style: text.copyWith(
                                fontSize: 40,
                                fontWeight: FontWeight.w400,
                                letterSpacing: -0.8,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        Text(
                          'Names the chords you play.',
                          style: text.copyWith(
                            fontSize: 54,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          PianoKeyboard(
            whiteKeyCount: 22,
            firstMidiNote: 41,
            height: _pianoHeight,
            highlightedNoteNumbers: const {58, 61, 65, 68},
          ),
        ],
      ),
    );
  }
}

/// Notes flowing into the names they could have, with the best one lit.
///
/// Google Play asks for the focus near the center, no black or white page, and
/// no devices or copies of the icon.
class _Graphic extends StatelessWidget {
  const _Graphic();

  static const _notes = ['D', 'F', 'A', 'C'];

  /// The app's first three readings of [_notes] in C major, best in the middle.
  static const _names = [
    ChordSymbolDisplayParts(root: 'F', quality: '6', bass: 'D'),
    ChordSymbolDisplayParts(root: 'D', quality: 'm7', bass: null),
    ChordSymbolDisplayParts(root: 'F', quality: '', bass: 'D'),
  ];

  static const _middle = 292.0;
  static const _noteX = 178.0;
  static const _noteSize = 64.0;
  static const _hub = Offset(424, _middle);
  static const _nameX = 566.0;

  static double _noteY(int i) => _middle + (i - 1.5) * 84;
  static double _nameY(int i) => _middle + (i - 1) * 125;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.titleLarge!;
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.2, 0.15),
                radius: 1.2,
                colors: [
                  Color(0xFF1B4A9E),
                  Color(0xFF14306E),
                  Color(0xFF0C1B45),
                ],
                stops: [0, 0.45, 1],
              ),
            ),
          ),
        ),
        const Positioned.fill(child: CustomPaint(painter: _Flow())),
        Positioned(
          left: 0,
          right: 0,
          top: 36,
          child: Text(
            'Understand every chord',
            textAlign: TextAlign.center,
            style: text.copyWith(
              color: const Color(0xFFF1F6FF),
              fontSize: 46,
              fontWeight: FontWeight.w600,
              letterSpacing: -1,
            ),
          ),
        ),
        for (final (i, note) in _notes.indexed)
          Positioned(
            left: _noteX - _noteSize / 2,
            top: _noteY(i) - _noteSize / 2,
            width: _noteSize,
            height: _noteSize,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF1D4A9C),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF6FAEFF), width: 2),
              ),
              child: Center(
                child: Text(
                  note,
                  style: text.copyWith(
                    color: const Color(0xFFF1F6FF),
                    fontSize: 32,
                    height: 1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        for (final (i, name) in _names.indexed) _name(name, i, best: i == 1),
      ],
    );
  }

  Widget _name(ChordSymbolDisplayParts name, int i, {required bool best}) {
    final height = best ? 132.0 : 84.0;
    return Positioned(
      left: _nameX,
      top: _nameY(i) - height / 2,
      width: best ? 300 : 196,
      height: height,
      child: Opacity(
        opacity: best ? 1 : 0.72,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(best ? 26 : 18),
            gradient: best
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF3F93FF), Color(0xFF1F66DB)],
                  )
                : null,
            color: best ? null : const Color(0xFF173C82),
            border: best
                ? null
                : Border.all(color: const Color(0xFF4C86DC), width: 1.5),
            boxShadow: best
                ? const [BoxShadow(color: Color(0x994C9BFF), blurRadius: 44)]
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ChordSymbolText(
              parts: name,
              maxSize: best ? 112 : 52,
              alignment: Alignment.center,
            ),
          ),
        ),
      ),
    );
  }
}

/// The lines from the notes to the hub and on to the names.
class _Flow extends CustomPainter {
  const _Flow();

  @override
  void paint(Canvas canvas, Size size) {
    const hub = _Graphic._hub;
    for (var i = 0; i < _Graphic._notes.length; i++) {
      final from = Offset(
        _Graphic._noteX + _Graphic._noteSize / 2,
        _Graphic._noteY(i),
      );
      _line(canvas, from, hub, 3, const Color(0xFF7DB8FF));
    }
    for (var i = 0; i < _Graphic._names.length; i++) {
      final best = i == 1;
      _line(
        canvas,
        hub,
        Offset(_Graphic._nameX, _Graphic._nameY(i)),
        best ? 6 : 2.5,
        best ? const Color(0xFF9CCBFF) : const Color(0xFF5E97E8),
      );
    }

    canvas
      ..drawCircle(
        hub,
        26,
        Paint()
          ..color = const Color(0xCC5AA6FF)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      )
      ..drawCircle(hub, 11, Paint()..color = const Color(0xFFE6F1FF));
  }

  void _line(Canvas canvas, Offset from, Offset to, double width, Color color) {
    final bend = (to.dx - from.dx) * 0.55;
    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..cubicTo(from.dx + bend, from.dy, to.dx - bend, to.dy, to.dx, to.dy);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    canvas
      ..drawPath(
        path,
        paint
          ..color = color.withValues(alpha: 0.55)
          ..strokeWidth = width * 3
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      )
      ..drawPath(
        path,
        paint
          ..color = color
          ..strokeWidth = width
          ..maskFilter = null,
      );
  }

  @override
  bool shouldRepaint(_Flow oldDelegate) => false;
}
