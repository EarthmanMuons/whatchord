import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/explore/providers/explore_seed_identity_provider.dart';
import 'package:whatchord_app/features/midi/midi_input_source.dart';
import 'package:whatchord_app/features/theory/theory.dart';

class _Notes extends Notifier<Set<int>> {
  @override
  Set<int> build() => const {};

  void set(Set<int> notes) => state = notes;
}

final _notesProvider = NotifierProvider<_Notes, Set<int>>(_Notes.new);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Explore opens the chord on screen while it is let go', () async {
    SharedPreferences.setMockInitialValues(const {});
    final prefs = await SharedPreferences.getInstance();

    fakeAsync((async) {
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          displayedChordClockProvider.overrideWithValue(
            async.getClock(DateTime(2026)).now,
          ),
          midiSoundingNoteNumbersProvider.overrideWith(
            (ref) => ref.watch(_notesProvider),
          ),
        ],
      );
      container.listen(exploreSeedIdentityProvider, (_, _) {});
      ChordQuality seed() =>
          container.read(exploreSeedIdentityProvider).quality;

      container.read(_notesProvider.notifier).set({60, 64, 67, 71});
      async.elapse(const Duration(milliseconds: 60));
      expect(seed(), ChordQuality.major7);

      async.elapse(const Duration(seconds: 2));
      container.read(_notesProvider.notifier).set({60, 64, 67});
      async.elapse(const Duration(milliseconds: 100));
      expect(
        container.read(bestChordCandidateProvider)?.identity.quality,
        ChordQuality.major,
      );
      expect(seed(), ChordQuality.major7);

      async.elapse(const Duration(milliseconds: 160));
      expect(seed(), ChordQuality.major);

      container.dispose();
      async.flushTimers();
    });
  });
}
