import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/features/piano/services/detent.dart';

void main() {
  late Detent detent;
  setUp(() => detent = Detent(hold: 10));

  ({double position, bool arrived}) move(double from, double delta) =>
      detent.move(from: from, delta: delta, target: 100);

  test('moves freely away from the target', () {
    expect(move(50, 5), (position: 55.0, arrived: false));
    expect(move(150, -5), (position: 145.0, arrived: false));
  });

  test('stops at the target from either side', () {
    expect(move(96, 6), (position: 100.0, arrived: true));
    detent.reset();
    expect(move(104, -6), (position: 100.0, arrived: true));
    detent.reset();
    expect(move(96, 4), (position: 100.0, arrived: true));
  });

  test('holds until pulled far enough, then leaves without a jump', () {
    expect(move(100, 6), (position: 100.0, arrived: false));
    expect(move(100, 4), (position: 100.0, arrived: false));
    expect(move(100, 3), (position: 103.0, arrived: false));
    expect(move(103, 3), (position: 106.0, arrived: false));
  });

  test('counts the overshoot toward leaving', () {
    move(96, 10);
    expect(move(100, 6), (position: 102.0, arrived: false));
  });

  test('lets a fast movement through', () {
    expect(move(90, 30), (position: 120.0, arrived: false));
  });

  test('forgets an unfinished pull on reset', () {
    move(100, 9);
    detent.reset();
    expect(move(100, 9), (position: 100.0, arrived: false));
  });
}
