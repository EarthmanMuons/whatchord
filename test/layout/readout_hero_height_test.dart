import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/features/layout/layout.dart';

void main() {
  double hero(double lane, {double detail = 108}) =>
      resolveReadoutHeroHeight(laneHeight: lane, detailHeight: detail);

  test('a roomy lane gives about half to the symbol', () {
    expect(hero(440), closeTo(440 * 0.48, 0.01));
  });

  test('a tight lane keeps room for the name and other readings', () {
    expect(hero(200), 200 - 108);
  });

  test('the symbol keeps a share when the text needs almost everything', () {
    expect(hero(200, detail: 190), closeTo(200 * 0.35, 0.01));
  });

  test('it never outgrows the lane', () {
    for (var lane = 0.0; lane <= 900; lane += 10) {
      expect(hero(lane), inInclusiveRange(0, lane));
    }
  });
}
