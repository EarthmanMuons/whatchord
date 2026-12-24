import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/features/layout/layout.dart';

void main() {
  const config = portraitCompactLayoutConfig;

  PortraitAnalysisLane lane(double height) => resolvePortraitAnalysisLane(
    config: config,
    laneHeight: height,
    textScale: 1,
  );

  test('a roomy lane uses the full card and top padding', () {
    final roomy = lane(500);
    expect(roomy.topPad, config.analysisTopPadMax);
    expect(roomy.cardHeight, config.analysisCardHeight);
  });

  test('the space above the card shrinks before the card does', () {
    final tight = lane(portraitAnalysisMinContent(config) - 32);
    expect(tight.topPad, config.analysisTopPadMin);
    expect(tight.cardHeight, config.analysisCardHeight);
    expect(tight.listMaxHeight, kPortraitAlternativeListReserve);
  });

  test('a crowded lane shrinks the card to keep the alternatives', () {
    final crowded = lane(260);
    expect(crowded.cardHeight, lessThan(config.analysisCardHeight));
    expect(crowded.listMaxHeight, kPortraitAlternativeListReserve);
  });

  test('everything fits down to the smallest card', () {
    for (var height = 150.0; height <= 600; height += 10) {
      final l = lane(height);
      expect(l.cardHeight, greaterThanOrEqualTo(kMinIdentityCardHeight));
      expect(
        l.topPad + l.cardHeight + config.analysisListGap + l.listMaxHeight,
        lessThanOrEqualTo(height),
        reason: 'lane height $height',
      );
    }
  });
}
