import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/features/piano/widgets/piano_keyboard/sticky_scroll_physics.dart';

void main() {
  late int arrivals;
  late bool canGlide;
  late StickyScrollSpot spot;
  late StickyScrollPhysics physics;

  setUp(() {
    arrivals = 0;
    canGlide = true;
    spot = StickyScrollSpot(
      target: () => 300,
      canGlide: () => canGlide,
      onArrive: () => arrivals++,
    );
    physics = StickyScrollPhysics(spot: spot);
  });

  ScrollMetrics at(double pixels, {double max = 1000}) => FixedScrollMetrics(
    minScrollExtent: 0,
    maxScrollExtent: max,
    pixels: pixels,
    viewportDimension: 400,
    axisDirection: AxisDirection.right,
    devicePixelRatio: 3,
  );

  double drag(double pixels, double offset) =>
      pixels - physics.applyPhysicsToUserOffset(at(pixels), offset);

  test('a drag stops at the spot once', () {
    spot.startDrag();
    expect(drag(296, -6), 300);
    expect(drag(300, -4), 300);
    expect(arrivals, 1);
    expect(drag(300, -10), 306);
    expect(arrivals, 1);
  });

  test('a drag that stops just short still arrives', () {
    spot.startDrag();
    expect(drag(296, -3.8), closeTo(299.8, 0.001));
    expect(arrivals, 0);
    expect(drag(299.8, -3), 300);
    expect(arrivals, 1);
  });

  test('a drag from the spot does not arrive', () {
    spot.startDrag();
    expect(drag(299.8, -3), 300);
    expect(arrivals, 0);
  });

  test('a drag elsewhere follows the finger', () {
    spot.startDrag();
    expect(drag(100, -6), 106);
    expect(arrivals, 0);
  });

  test('letting go nearby glides to the spot', () {
    spot.startDrag();
    final glide = physics.createBallisticSimulation(at(290), 0)!;
    expect(glide.x(5), closeTo(300, 0.5));
    expect(arrivals, 1);
  });

  test('letting go far away, or with less motion, stays put', () {
    spot.startDrag();
    expect(physics.createBallisticSimulation(at(250), 0), isNull);
    canGlide = false;
    spot.startDrag();
    expect(physics.createBallisticSimulation(at(290), 0), isNull);
    expect(arrivals, 0);
  });

  test('scrolling that no finger started never glides', () {
    expect(physics.createBallisticSimulation(at(290), 0), isNull);
  });

  test('a keyboard that fits does not catch', () {
    final offset = physics.applyPhysicsToUserOffset(at(0, max: 0), -6);
    expect(offset, isNot(0));
    expect(arrivals, 0);
  });
}
