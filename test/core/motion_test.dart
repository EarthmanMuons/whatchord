import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/core/widgets/motion.dart';

void main() {
  const duration = Duration(milliseconds: 200);

  Motion motion({bool disableAnimations = false, bool reduceMotion = false}) =>
      Motion.fromFeatures(
        disableAnimations: disableAnimations,
        reduceMotion: reduceMotion,
      );

  test('either platform setting reduces motion', () {
    expect(motion().reduced, isFalse);
    expect(motion(disableAnimations: true).reduced, isTrue);
    expect(motion(reduceMotion: true).reduced, isTrue);
  });

  test('reduced motion travels at once', () {
    expect(motion().travel(duration), duration);
    expect(motion(reduceMotion: true).travel(duration), Duration.zero);
  });
}
