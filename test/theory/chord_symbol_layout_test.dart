import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/features/theory/theory.dart';

ChordSymbolDisplayParts _parts(String root, String quality, [String? bass]) =>
    ChordSymbolDisplayParts(root: root, quality: quality, bass: bass);

void main() {
  group('splitChordSymbol', () {
    test('moves the closing group and bass to the second line', () {
      final split = splitChordSymbol(_parts('E♭', 'maj7(♯11,♭13)', 'B♭'));
      expect(split, (quality: 'maj7', group: '(♯11,♭13)'));
    });

    test('moves a bass on its own', () {
      expect(splitChordSymbol(_parts('C', '6/9', 'E')), (
        quality: '6/9',
        group: '',
      ));
    });

    test('keeps an undivided name whole', () {
      expect(splitChordSymbol(_parts('C', 'maj7')), isNull);
      expect(splitChordSymbol(_parts('C', '')), isNull);
    });
  });

  group('resolveChordSymbolLayout', () {
    ChordSymbolLayout resolve(
      double oneWidth, {
      double? twoWidth,
      double maxHeight = 200,
    }) => resolveChordSymbolLayout(
      oneLine: (width: oneWidth, height: 100),
      twoLine: twoWidth == null ? null : (width: twoWidth, height: 200),
      maxWidth: 300,
      maxHeight: maxHeight,
    );

    test('a short name takes the largest size', () {
      expect(
        resolve(100, twoWidth: 80),
        const ChordSymbolLayout(scale: 1, twoLines: false),
      );
    });

    test('a medium name steps down', () {
      expect(
        resolve(360),
        const ChordSymbolLayout(scale: 0.8, twoLines: false),
      );
    });

    test('a long name breaks when that keeps it larger', () {
      expect(
        resolve(600, twoWidth: 300),
        const ChordSymbolLayout(scale: 1, twoLines: true),
      );
    });

    test('a short space keeps a long name on one line', () {
      expect(
        resolve(600, twoWidth: 300, maxHeight: 90),
        const ChordSymbolLayout(scale: 0.5, twoLines: false),
      );
    });

    test('a name too long for every step still fits', () {
      final layout = resolve(1500);
      expect(1500 * layout.scale, lessThanOrEqualTo(300));
    });
  });
}
