import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:whatchord/whatchord.dart';

import 'package:whatchord_app/core/core.dart';

import '../services/chord_symbol_layout.dart';

const _chordFont = 'Sofia Sans Condensed';
const _symbolFont = 'WhatChord Symbols';

/// The symbol font has taller capitals than the chord font.
const _symbolFontScale = 0.9;

/// Everything after the root is set slightly smaller.
const _detailScale = 0.82;

const _lineHeight = 1.0;

const _intervalArrow = '→';

final _symbolRun = RegExp('[♭♮♯𝄪𝄫°øΔ−+]+', unicode: true);

/// A chord symbol as a styled span, for use inside running text. [size] is the
/// root's font size.
TextSpan chordSymbolSpan(
  ChordSymbolDisplayParts parts, {
  required double size,
  required ChordColors colors,
}) => _symbolSpan(parts, size, colors, _rootGap(size));

/// The space after the root, relative to its size. Small symbols need more.
double _rootGap(double size) => size < 48 ? 0.3 : 0.18;

TextSpan _symbolSpan(
  ChordSymbolDisplayParts parts,
  double size,
  ChordColors colors,
  double rootGap,
) {
  return TextSpan(
    children: [
      _rootSpan(parts.root, size, colors.root),
      if (parts.quality.startsWith(_intervalArrow))
        ..._intervalSpans(parts.quality.substring(1), size, colors)
      else if (parts.quality.isNotEmpty) ...[
        // A scale's name brings its own space.
        if (!parts.quality.startsWith(' ')) _gap(size * rootGap),
        _detailSpan(parts.quality, size, colors.detail),
      ],
      if (parts.hasBass) _bassSpan(parts.bassRequired, size, colors.bass),
    ],
  );
}

/// A chord symbol sized to fill its space in steady steps. A long name breaks
/// onto a second line when that lets it stay larger.
class ChordSymbolText extends StatelessWidget {
  const ChordSymbolText({
    super.key,
    required this.parts,
    required this.maxSize,
    this.alignment = Alignment.bottomLeft,
    this.colors,
  });

  /// The two notes of an interval, with the lower one lettered as a root.
  ChordSymbolText.interval(
    String lower,
    String upper, {
    super.key,
    required this.maxSize,
    this.alignment = Alignment.bottomLeft,
  }) : parts = ChordSymbolDisplayParts(
         root: lower,
         quality: '$_intervalArrow$upper',
         bass: null,
       ),
       colors = null;

  final ChordSymbolDisplayParts parts;

  /// The root's font size when there is room for it.
  final double maxSize;
  final Alignment alignment;

  /// The theme's chord colors when null.
  final ChordColors? colors;

  @override
  Widget build(BuildContext context) {
    final colors = this.colors ?? ChordColors.of(context);
    final direction = Directionality.of(context);
    // Fixed as the symbol shrinks, so its measured width scales evenly.
    final rootGap = _rootGap(maxSize);

    TextPainter painter(TextSpan span, double size) => TextPainter(
      text: span,
      textDirection: direction,
      strutStyle: _strut(size),
    )..layout();

    // How far the baseline sits above the bottom at full size.
    final fullSize = painter(
      _symbolSpan(parts, maxSize, colors, rootGap),
      maxSize,
    );
    final descent =
        fullSize.height -
        fullSize.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    fullSize.dispose();

    ({double width, double height}) measure(TextSpan span) {
      final text = painter(span, maxSize);
      final size = (width: text.width, height: text.height);
      text.dispose();
      return size;
    }

    TextSpan oneLine(double size) => _symbolSpan(parts, size, colors, rootGap);

    final split = splitChordSymbol(parts);
    TextSpan twoLines(double size) => TextSpan(
      children: [
        _rootSpan(parts.root, size, colors.root),
        if (split!.quality.isNotEmpty) ...[
          _gap(size * rootGap),
          _detailSpan(split.quality, size, colors.detail),
        ],
        const TextSpan(text: '\n'),
        _detailSpan(split.group, size, colors.detail),
        if (parts.hasBass) _bassSpan(parts.bassRequired, size, colors.bass),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final one = measure(oneLine(maxSize));
        final two = split == null ? null : measure(twoLines(maxSize));
        final layout = resolveChordSymbolLayout(
          oneLine: one,
          twoLine: two,
          maxWidth: constraints.maxWidth,
          maxHeight: constraints.maxHeight,
        );
        final size = maxSize * layout.scale;
        // Smaller sizes have less below the baseline. Lifting them by the
        // difference keeps every symbol on the same line, as far as the box
        // has room above.
        final height = (layout.twoLines ? two! : one).height * layout.scale;
        final lift = math.min(
          descent * (1 - layout.scale),
          math.max(0.0, constraints.maxHeight - height),
        );
        return Align(
          alignment: alignment,
          widthFactor: constraints.hasBoundedWidth ? null : 1,
          heightFactor: constraints.hasBoundedHeight ? null : 1,
          child: Transform.translate(
            offset: Offset(0, -alignment.y * lift),
            child: Text.rich(
              layout.twoLines ? twoLines(size) : oneLine(size),
              strutStyle: _strut(size),
              textScaler: TextScaler.noScaling,
              softWrap: false,
              overflow: TextOverflow.visible,
            ),
          ),
        );
      },
    );
  }
}

StrutStyle _strut(double size) => StrutStyle(
  fontFamily: _chordFont,
  fontSize: size,
  height: _lineHeight,
  forceStrutHeight: true,
);

TextSpan _rootSpan(String root, double size, Color color) =>
    _runs(root, size, color, 700);

TextSpan _detailSpan(String text, double size, Color color) =>
    _runs(text, size * _detailScale, color, 400);

/// A space set at [size], which keeps the symbol in one piece.
TextSpan _gap(double size) => TextSpan(
  text: '\u00A0',
  style: TextStyle(fontFamily: _chordFont, fontSize: size),
);

/// The arrow up to an interval's other note.
List<TextSpan> _intervalSpans(String upper, double size, ChordColors colors) =>
    [
      _gap(size * 0.7),
      _runs(_intervalArrow, size * 0.55, colors.bass, 400),
      _gap(size * 0.7),
      _detailSpan(upper, size, colors.detail),
    ];

/// A little air around the slash keeps the bass apart from a 6/9.
TextSpan _bassSpan(String bass, double size, Color color) {
  final gap = _gap(size * 0.35);
  return TextSpan(
    children: [
      gap,
      _detailSpan('/', size, color),
      gap,
      _detailSpan(bass, size, color),
    ],
  );
}

/// Accidentals and quality marks come from the symbol font, scaled to match the
/// letters around them.
TextSpan _runs(String text, double size, Color color, double weight) {
  final letters = TextStyle(
    fontFamily: _chordFont,
    fontFamilyFallback: const [_symbolFont, 'Inter'],
    fontSize: size,
    fontWeight: weight >= 700 ? FontWeight.w700 : FontWeight.w400,
    fontVariations: [FontVariation.weight(weight)],
    letterSpacing: size * -0.02,
    color: color,
    height: _lineHeight,
  );
  final symbols = letters.copyWith(
    fontFamily: _symbolFont,
    fontFamilyFallback: const ['Inter'],
    fontSize: size * _symbolFontScale,
    letterSpacing: size * -0.05,
  );

  final spans = <InlineSpan>[];
  text.splitMapJoin(
    _symbolRun,
    onMatch: (match) {
      spans.add(TextSpan(text: match[0], style: symbols));
      return '';
    },
    onNonMatch: (rest) {
      if (rest.isNotEmpty) spans.add(TextSpan(text: rest, style: letters));
      return '';
    },
  );
  return TextSpan(children: spans);
}
