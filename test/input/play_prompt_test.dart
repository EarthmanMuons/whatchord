import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/features/input/input.dart';

class _IdleStub extends InputIdleNotifier {
  @override
  InputIdleState build() => const InputIdleState(
    cooldown: Duration(seconds: 8),
    hasSeenEngagement: false,
    isEngagedNow: false,
    lastReleaseAt: null,
    isEligible: true,
  );

  void engage({required bool engaged}) =>
      state = state.copyWith(isEngagedNow: engaged, isEligible: false);
}

void main() {
  test('the prompt returns after a short quiet, not between chords', () {
    fakeAsync((async) {
      final container = ProviderContainer(
        overrides: [inputIdleProvider.overrideWith(_IdleStub.new)],
      );
      final prompt = container.listen(playPromptVisibleProvider, (_, _) {});
      final idle = container.read(inputIdleProvider.notifier) as _IdleStub;
      expect(prompt.read(), isTrue);

      idle.engage(engaged: true);
      expect(prompt.read(), isFalse);

      idle.engage(engaged: false);
      async.elapse(playPromptDelay ~/ 2);
      idle.engage(engaged: true);
      async.elapse(playPromptDelay);
      expect(prompt.read(), isFalse);

      idle.engage(engaged: false);
      async.elapse(playPromptDelay);
      expect(prompt.read(), isTrue);
      container.dispose();
    });
  });
}
