import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/features/demo/widgets/demo_callout_overlay.dart';

void main() {
  const screen = Rect.fromLTWH(0, 0, 400, 800);

  test('the outline surrounds its target', () {
    const target = Rect.fromLTWH(100, 200, 200, 120);
    final outline = calloutOutline(target, screen).outerRect;
    expect(outline.contains(target.topLeft), isTrue);
    expect(outline.contains(target.bottomRight), isTrue);
    expect(outline.center, target.center);
  });

  test('the outline of a target at the edge stays on screen', () {
    const target = Rect.fromLTWH(352, 0, 48, 48);
    final outline = calloutOutline(target, screen).outerRect;
    expect(outline.right, lessThan(screen.right));
    expect(outline.top, greaterThan(screen.top));
  });
}
