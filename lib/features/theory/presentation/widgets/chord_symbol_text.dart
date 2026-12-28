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

final _symbolRun = RegExp('[♭♮♯𝄪𝄫°øΔ−+]+', unicode: true);

/// A chord symbol as a styled span, for use inside running text. [size] is the
/// root's font size.
TextSpan chordSymbolSpan(
  ChordSymbolDisplayParts parts, {
  required double size,
  required ChordColors colors,
}) {
  return TextSpan(
    children: [
      _rootSpan(parts.root, size, colors.root),
      _detailSpan(parts.quality, size, colors.detail),
      if (parts.hasBass) _bassSpan(parts.bassRequired, size, colors.detail),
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
  });

  /// Plain words, such as an interval name, in the chord lettering.
  ChordSymbolText.words(
    String words, {
    super.key,
    required this.maxSize,
    this.alignment = Alignment.bottomLeft,
  }) : parts = ChordSymbolDisplayParts(root: '', quality: words, bass: null);

  final ChordSymbolDisplayParts parts;

  /// The root's font size when there is room for it.
  final double maxSize;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final colors = ChordColors.of(context);
    final direction = Directionality.of(context);

    TextPainter painter(TextSpan span, double size) => TextPainter(
      text: span,
      textDirection: direction,
      strutStyle: _strut(size),
    )..layout();

    ({double width, double height}) measure(TextSpan span) {
      final text = painter(span, maxSize);
      final size = (width: text.width, height: text.height);
      text.dispose();
      return size;
    }

    TextSpan oneLine(double size) =>
        chordSymbolSpan(parts, size: size, colors: colors);

    final split = splitChordSymbol(parts);
    TextSpan twoLines(double size) => TextSpan(
      children: [
        _rootSpan(parts.root, size, colors.root),
        _detailSpan(split!.quality, size, colors.detail),
        const TextSpan(text: '\n'),
        _detailSpan(split.group, size, colors.detail),
        if (parts.hasBass) _bassSpan(parts.bassRequired, size, colors.detail),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = resolveChordSymbolLayout(
          oneLine: measure(oneLine(maxSize)),
          twoLine: split == null ? null : measure(twoLines(maxSize)),
          maxWidth: constraints.maxWidth,
          maxHeight: constraints.maxHeight,
        );
        final size = maxSize * layout.scale;
        return Align(
          alignment: alignment,
          widthFactor: constraints.hasBoundedWidth ? null : 1,
          heightFactor: constraints.hasBoundedHeight ? null : 1,
          child: Text.rich(
            layout.twoLines ? twoLines(size) : oneLine(size),
            strutStyle: _strut(size),
            textScaler: TextScaler.noScaling,
            softWrap: false,
            overflow: TextOverflow.visible,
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

/// A little air around the slash keeps the bass apart from a 6/9.
TextSpan _bassSpan(String bass, double size, Color color) {
  final gap = TextSpan(
    text: ' ',
    style: TextStyle(fontFamily: _chordFont, fontSize: size * 0.35),
  );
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
