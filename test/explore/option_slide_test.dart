import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/features/explore/services/option_slide.dart';
import 'package:whatchord_app/features/theory/theory.dart';

void main() {
  group('SlideValue', () {
    // Another quality can take away the fifth, the ninth, and the bass.
    final start = ChordConstruction(
      rootPc: 0,
      quality: ChordQuality.dominant7Flat5,
      extensions: const {ChordExtension.nine},
      bassPc: 4,
    );

    test('sliding through every quality and back loses nothing', () {
      final chord = SlideValue(start)..beginSlide();
      for (final quality in [...BaseQuality.values, BaseQuality.major]) {
        chord.apply((from) => constructionWithBaseQuality(from, quality));
      }
      chord.endSlide();

      expect(chord.value, start);
    });

    test('separate taps build on each other', () {
      final chord = SlideValue(start);
      for (final quality in [BaseQuality.power, BaseQuality.major]) {
        chord.apply((from) => constructionWithBaseQuality(from, quality));
      }

      expect(chord.value.baseQuality, BaseQuality.major);
      expect(chord.value, isNot(start));
    });

    test('reports only real changes', () {
      final value = SlideValue(1);
      expect(value.apply((_) => 1), isFalse);
      expect(value.apply((_) => 2), isTrue);
    });

    test('setting a value ends the slide', () {
      final value = SlideValue(1)
        ..beginSlide()
        ..set(5);
      value.apply((from) => from + 1);
      expect(value.value, 6);
    });
  });

  group('nearestOption', () {
    int at(double x, double y) => nearestOption(
      Offset(x, y),
      size: const Size(400, 100),
      columns: 4,
      count: 7,
    );

    test('finds the option under the finger', () {
      expect(at(50, 20), 0);
      expect(at(350, 20), 3);
      expect(at(150, 80), 5);
    });

    test('keeps the nearest option when the finger drifts away', () {
      expect(at(-60, -200), 0);
      expect(at(900, 20), 3);
      expect(at(150, 500), 5);
    });

    test('uses the last option beside a short row', () {
      expect(at(390, 90), 6);
    });
  });

  group('optionColumns', () {
    int columns(double width, int count) =>
        optionColumns(width: width, count: count, minWidth: 64);

    test('uses one row when everything fits', () {
      expect(columns(350, 5), 5);
      expect(columns(520, 8), 8);
    });

    test('splits into even rows otherwise', () {
      expect(columns(350, 8), 4);
      expect(columns(350, 7), 4);
      expect(columns(320, 6), 3);
    });

    test('leaves space beside a few buttons', () {
      expect(optionColumns(width: 350, count: 1, minWidth: 64, atLeast: 4), 4);
    });

    test('never returns zero', () {
      expect(columns(10, 3), 1);
      expect(columns(350, 1), 1);
    });
  });
}
