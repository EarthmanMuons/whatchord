import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// A value that can be changed by sliding across options. Every step of a slide
/// starts from the value it began with, so passing over an option and moving on
/// loses nothing.
class SlideValue<T extends Object> {
  SlideValue(this._value);

  T _value;
  T? _start;

  T get value => _value;

  void beginSlide() => _start = _value;

  void endSlide() => _start = null;

  /// Applies [change] to where the slide began, or to the current value outside
  /// a slide. Returns whether the value changed.
  bool apply(T Function(T from) change) {
    final next = change(_start ?? _value);
    if (next == _value) return false;
    _value = next;
    return true;
  }

  /// Replaces the value and ends any slide.
  void set(T value) {
    _start = null;
    _value = value;
  }
}

/// The option nearest [position] in a grid filling [size], even when the finger
/// has drifted outside it.
int nearestOption(
  Offset position, {
  required Size size,
  required int columns,
  required int count,
}) {
  final rows = (count / columns).ceil();
  int cell(double at, double extent, int cells) =>
      extent <= 0 ? 0 : (at / (extent / cells)).floor().clamp(0, cells - 1);
  return math.min(
    cell(position.dy, size.height, rows) * columns +
        cell(position.dx, size.width, columns),
    count - 1,
  );
}

/// How many columns to use for [count] options so that each is at least
/// [minWidth] wide and the rows come out even. Asks for [atLeast] columns when
/// they fit, leaving some empty if need be.
int optionColumns({
  required double width,
  required int count,
  required double minWidth,
  int atLeast = 1,
}) {
  final most = math.max(1, (width / minWidth).floor());
  final rows = (count / most).ceil();
  return math.max((count / rows).ceil(), math.min(atLeast, most));
}
