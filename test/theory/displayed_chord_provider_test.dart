import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:whatchord_app/core/providers/shared_preferences_provider.dart';
import 'package:whatchord_app/features/demo/demo.dart';
import 'package:whatchord_app/features/lookup/lookup.dart';
import 'package:whatchord_app/features/midi/midi_input_source.dart';
import 'package:whatchord_app/features/theory/theory.dart';

class _NotesNotifier extends Notifier<Set<int>> {
  @override
  Set<int> build() => const {};

  void set(Set<int> notes) => state = notes;
}

final _midiNotesProvider = NotifierProvider<_NotesNotifier, Set<int>>(
  _NotesNotifier.new,
);

final _demoNotesProvider = NotifierProvider<_NotesNotifier, Set<int>>(
  _NotesNotifier.new,
);

/// Bypasses the real demo notifier's enter/exit side effects; tests only need
/// the mode flag to flip.
class _StubDemoModeNotifier extends DemoModeNotifier {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const cMajor = {60, 64, 67};
  const cMajorDoubled = {60, 64, 67, 76};
  const fMajor = {65, 69, 72};
  const fMajorDoubled = {65, 69, 72, 77};

  late DateTime now;
  DateTime clock() => now;

  Future<ProviderContainer> makeContainer({
    List<Override> overrides = const [],
  }) async {
    now = DateTime(2026, 1, 1, 12);
    SharedPreferences.setMockInitialValues(const {});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        displayedChordClockProvider.overrideWithValue(clock),
        midiSoundingNoteNumbersProvider.overrideWith(
          (ref) => ref.watch(_midiNotesProvider),
        ),
        demoModeProvider.overrideWith(_StubDemoModeNotifier.new),
        demoSoundingNoteNumbersProvider.overrideWith(
          (ref) => ref.watch(_demoNotesProvider),
        ),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      settledChordProvider,
      (previous, next) {},
    );
    addTearDown(subscription.close);
    return container;
  }

  Future<void> play(ProviderContainer container, Set<int> notes) async {
    container.read(_midiNotesProvider.notifier).set(notes);
    await pumpEventQueue();
  }

  void advance(Duration duration) => now = now.add(duration);

  late ProviderContainer container;

  /// Runs [body] on a fake clock that also drives the display's own.
  Future<void> timed(void Function(FakeAsync async) body) async {
    container = await makeContainer();
    fakeAsync((async) {
      container
        ..listen(displayedChordProvider, (_, _) {})
        ..listen(spokenIdentityProvider, (_, _) {});
      async.flushMicrotasks();
      body(async);
    });
  }

  void wait(FakeAsync async, int ms) {
    // Step the clock with the timers, so each reads the time it fires at.
    for (var i = 0; i < ms; i++) {
      now = now.add(const Duration(milliseconds: 1));
      async.elapse(const Duration(milliseconds: 1));
    }
  }

  void set(FakeAsync async, Set<int> notes) {
    container.read(_midiNotesProvider.notifier).set(notes);
    async.elapse(Duration.zero);
  }

  int? settledRoot(ProviderContainer container) =>
      container.read(settledChordProvider)?.identity.rootPc;

  test('a chord settles only after surviving the stability window', () async {
    final container = await makeContainer();

    await play(container, cMajor);
    expect(container.read(settledChordProvider), isNull);

    // A same-identity revoicing past the window promotes on the next frame.
    advance(const Duration(milliseconds: 250));
    await play(container, cMajorDoubled);
    expect(settledRoot(container), 0);
  });

  test('the previous chord holds while a challenger proves itself', () async {
    final container = await makeContainer();
    await play(container, cMajor);
    advance(const Duration(milliseconds: 250));
    await play(container, cMajorDoubled);
    expect(settledRoot(container), 0);

    await play(container, fMajor);
    expect(settledRoot(container), 0);

    advance(const Duration(milliseconds: 250));
    await play(container, fMajorDoubled);
    expect(settledRoot(container), 5);
  });

  test('the warmup timer promotes without an input change', () {
    return timed((async) {
      set(async, cMajor);
      expect(container.read(settledChordProvider), isNull);

      wait(async, 210);
      expect(settledRoot(container), 0);
    });
  });

  test('silence clears the settled chord', () async {
    final container = await makeContainer();
    await play(container, cMajor);
    advance(const Duration(milliseconds: 250));
    await play(container, cMajorDoubled);
    expect(settledRoot(container), 0);

    await play(container, const <int>{});
    expect(container.read(settledChordProvider), isNull);
  });

  test('demo playback settles too', () async {
    final container = await makeContainer();
    container.read(demoModeProvider.notifier as dynamic).set(true);
    container.read(_demoNotesProvider.notifier).set(cMajor);
    await pumpEventQueue();
    expect(container.read(settledChordProvider), isNull);

    advance(const Duration(milliseconds: 250));
    container.read(_demoNotesProvider.notifier).set(cMajorDoubled);
    await pumpEventQueue();
    expect(settledRoot(container), 0);
  });

  test('entered notes explain their ranking', () async {
    final container = await makeContainer();
    final lookup = container.read(lookupModeProvider.notifier)..enter();
    for (final pc in [0, 4, 7]) {
      lookup.addNote(pc);
    }
    await pumpEventQueue();

    final explained = container.read(rankedChordCandidateDebugProvider);
    expect(explained, isNotEmpty);
    expect(
      explained.first.candidate.identity,
      container.read(bestChordCandidateProvider)!.identity,
    );
  });

  test('the held display bridges the note-dyad-chord warmup', () {
    return timed((async) {
      final held = container.listen(heldIdentityDisplayProvider, (_, _) {});

      set(async, {60});
      expect(held.read(), isA<NoteDisplay>());

      set(async, {60, 64});
      expect(held.read(), isA<IntervalDisplay>());

      // The third note enters chord mode; the interval label holds until the
      // chord shows instead of flashing the waiting placeholder.
      set(async, cMajor);
      expect(held.read(), isA<IntervalDisplay>());

      wait(async, 30);
      expect(held.read(), isA<ChordDisplay>());

      set(async, const {});
      expect(held.read(), isNull);
    });
  });

  test('lookup bypasses the timing for instant manual feedback', () async {
    final container = await makeContainer(
      overrides: [lookupModeProvider.overrideWith(_StubLookupNotifier.new)],
    );
    await pumpEventQueue();
    expect(container.read(displayedChordProvider), isNull);
    expect(container.read(displayedBestCandidateProvider)?.identity.rootPc, 0);
  });

  group('on screen', () {
    int? shownRoot() => container.read(displayedChordProvider)?.identity.rootPc;
    String? spoken() => container.read(spokenIdentityProvider)?.semanticLabel;

    test('a pressed chord shows at once and is spoken once settled', () {
      return timed((async) {
        set(async, cMajor);
        wait(async, 30);
        expect(shownRoot(), 0);
        expect(spoken(), isNull);

        wait(async, 200);
        expect(spoken(), contains('C major'));
      });
    });

    test('steady presses do not postpone the display', () {
      return timed((async) {
        set(async, {60, 64, 67});
        wait(async, 15);
        set(async, {60, 64, 67, 72});
        wait(async, 15);
        expect(shownRoot(), 0);
      });
    });

    test('an uneven release keeps the chord on screen', () {
      return timed((async) {
        set(async, {57, 60, 64, 67});
        wait(async, 500);
        expect(shownRoot(), 9);

        set(async, {60, 64, 67});
        wait(async, 150);
        expect(shownRoot(), 9);

        // What is left becomes the chord if it is really held.
        wait(async, 60);
        expect(shownRoot(), 0);
        wait(async, 10);
        expect(spoken(), contains('C major'));
      });
    });

    test('notes that lift just after the next chord do not delay it', () {
      return timed((async) {
        set(async, cMajor);
        wait(async, 500);
        set(async, {...cMajor, ...fMajor});
        wait(async, 100);
        set(async, fMajor);
        wait(async, 30);
        expect(shownRoot(), 5);
        expect(spoken(), contains('C major'));

        wait(async, 200);
        expect(spoken(), contains('F major'));
      });
    });

    test('a passing chord is shown but not spoken', () {
      return timed((async) {
        set(async, cMajor);
        wait(async, 500);
        set(async, fMajor);
        wait(async, 50);
        expect(shownRoot(), 5);
        set(async, cMajor);
        wait(async, 30);
        expect(shownRoot(), 0);
        expect(spoken(), contains('C major'));
      });
    });

    test('notes and intervals on the way to a chord are not spoken', () {
      return timed((async) {
        set(async, {60});
        wait(async, 150);
        set(async, {60, 64});
        wait(async, 190);
        expect(spoken(), isNull);

        // The interval's time runs out while the chord is still warming up.
        set(async, cMajor);
        wait(async, 20);
        expect(spoken(), isNull);
        wait(async, 200);
        expect(spoken(), contains('C major'));
      });
    });

    test('a held note or interval is spoken', () {
      return timed((async) {
        set(async, {60});
        wait(async, 210);
        expect(spoken(), startsWith('C'));

        set(async, {60, 64});
        wait(async, 210);
        expect(spoken(), contains('3rd'));
      });
    });

    test('notes left over from a release are not spoken', () {
      return timed((async) {
        set(async, cMajor);
        wait(async, 500);
        set(async, {60, 64});
        wait(async, 100);
        expect(spoken(), contains('C major'));
        set(async, const {});
        wait(async, 300);
        expect(spoken(), isNull);
      });
    });

    test('entered notes are spoken at once', () {
      return timed((async) {
        final lookup = container.read(lookupModeProvider.notifier)..enter();
        lookup.addNote(0);
        async.elapse(Duration.zero);
        expect(spoken(), startsWith('C'));
      });
    });

    test('silence clears both at once', () {
      return timed((async) {
        set(async, cMajor);
        wait(async, 500);
        set(async, const {});
        expect(shownRoot(), isNull);
        expect(spoken(), isNull);
      });
    });
  });
}

/// A C major selection on the lookup pad, active from the start.
class _StubLookupNotifier extends LookupModeNotifier {
  @override
  LookupState build() =>
      const LookupState(active: true, pitchClasses: [0, 4, 7]);
}
