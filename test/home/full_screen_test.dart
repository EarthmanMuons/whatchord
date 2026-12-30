import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/home/providers/full_screen_notifier.dart';
import 'package:whatchord_app/features/home/widgets/full_screen.dart';
import 'package:whatchord_app/features/lookup/lookup.dart';
import 'package:whatchord_app/features/midi/midi.dart';
import 'package:whatchord_app/features/midi/providers/midi_ble_service_provider.dart';
import 'package:whatchord_app/features/onboarding/onboarding.dart';

import '../midi/fake_midi_ble_service.dart';

class _Phase extends Notifier<MidiConnectionPhase> {
  @override
  MidiConnectionPhase build() => MidiConnectionPhase.connected;

  void set(MidiConnectionPhase phase) => state = phase;
}

final _phaseProvider = NotifierProvider<_Phase, MidiConnectionPhase>(
  _Phase.new,
);

void main() {
  late ProviderContainer container;

  FullScreenNotifier notifier() => container.read(fullScreenProvider.notifier);
  bool active() => container.read(fullScreenActiveProvider);
  bool bar() => container.read(fullScreenBarVisibleProvider);

  Future<void> finish(WidgetTester tester) async {
    await tester.pump();
    container.dispose();
  }

  void start() {
    container = ProviderContainer(
      overrides: [
        midiBleServiceProvider.overrideWithValue(FakeMidiBleService()),
        idleAfterProvider.overrideWith(fullScreenIdleAfter),
        midiConnectionStatusProvider.overrideWith(
          (ref) =>
              MidiConnectionStatus(phase: ref.watch(_phaseProvider), title: ''),
        ),
      ],
    );
    container.listen(fullScreenBarVisibleProvider, (_, _) {});
  }

  testWidgets('opens without the bar', (tester) async {
    start();
    expect(active(), isFalse);
    expect(bar(), isFalse);

    notifier().enter();
    expect(active(), isTrue);
    expect(bar(), isFalse);
    await finish(tester);
  });

  testWidgets('the bar leaves by itself', (tester) async {
    start();
    notifier().enter();
    notifier().toggleBar();
    expect(bar(), isTrue);

    await tester.pump(fullScreenBarDuration);
    expect(active(), isTrue);
    expect(bar(), isFalse);
    await finish(tester);
  });

  testWidgets('a tap calls the bar, and another sends it away', (tester) async {
    start();
    notifier().toggleBar();
    expect(active(), isFalse);

    notifier().enter();
    notifier().toggleBar();
    expect(bar(), isTrue);
    notifier().toggleBar();
    expect(bar(), isFalse);
    await finish(tester);
  });

  testWidgets('the bar stays while keyboard focus is in it', (tester) async {
    start();
    notifier().enter();
    notifier().showBar();
    notifier().holdBar(true);
    await tester.pump(fullScreenBarDuration * 2);
    expect(bar(), isTrue);

    notifier().holdBar(false);
    expect(bar(), isTrue);
    await tester.pump(fullScreenBarDuration);
    expect(bar(), isFalse);
    await finish(tester);
  });

  testWidgets('leaving cancels the timer', (tester) async {
    start();
    notifier().enter();
    notifier().toggleBar();
    notifier().exit();
    await tester.pump(fullScreenBarDuration);
    expect(active(), isFalse);
    await finish(tester);
  });

  testWidgets('the bar stays while disconnected and names what connects', (
    tester,
  ) async {
    start();
    notifier().enter();

    container.read(_phaseProvider.notifier).set(MidiConnectionPhase.retrying);
    await tester.pump(fullScreenBarDuration * 2);
    expect(bar(), isTrue);

    container.read(_phaseProvider.notifier).set(MidiConnectionPhase.connected);
    await tester.pump();
    expect(bar(), isTrue);
    await tester.pump(fullScreenBarDuration);
    expect(bar(), isFalse);
    await finish(tester);
  });

  testWidgets('note entry closes it and keeps it closed', (tester) async {
    start();
    notifier().enter();
    container.read(lookupModeProvider.notifier).enter();
    await tester.pump();
    expect(active(), isFalse);

    notifier().enter();
    expect(active(), isFalse);
    await finish(tester);
  });

  testWidgets('the first-chord guide keeps it closed', (tester) async {
    start();
    container.read(firstChordGuideActiveProvider.notifier).start();
    notifier().enter();
    expect(active(), isFalse);
    await finish(tester);
  });

  testWidgets('the screen stays lit longer while it is open', (tester) async {
    start();
    expect(container.read(idleAfterProvider), defaultIdleAfter);
    notifier().enter();
    expect(container.read(idleAfterProvider), const Duration(minutes: 10));
    notifier().exit();
    expect(container.read(idleAfterProvider), defaultIdleAfter);
    await finish(tester);
  });

  test('the symbol is limited by height, then width', () {
    expect(
      fullScreenSymbolSize(width: 700, height: 102, isLandscape: true),
      closeTo(100, 0.01),
    );
    expect(
      fullScreenSymbolSize(width: 700, height: 900, isLandscape: true),
      210,
    );
  });
}
