import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/lookup/lookup.dart';
import 'package:whatchord_app/features/onboarding/onboarding.dart';
import 'package:whatchord_app/features/theory/theory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('steps', () {
    int? next(List<int> notes) =>
        FirstChordGuide.forNotes(notes).nextPitchClass;
    bool canFinish(List<int> notes) =>
        FirstChordGuide.forNotes(notes).canFinish;

    test('lead through C major to the optional B', () {
      expect(next([]), 0);
      expect(next([0]), 4);
      expect(next([0, 4]), 7);
      expect(canFinish([0, 4]), isFalse);
      expect(next([0, 4, 7]), 11);
      expect(canFinish([0, 4, 7]), isTrue);
      expect(next([0, 4, 7, 11]), isNull);
      expect(canFinish([0, 4, 7, 11]), isTrue);
    });

    test('allow the notes in another order', () {
      expect(next([0, 7]), 4);
    });

    test('accept any three different notes as a chord', () {
      expect(next([2]), isNull);
      expect(canFinish([2, 5]), isFalse);
      expect(canFinish([2, 5, 9]), isTrue);
    });

    test('name notes the way the pad does', () {
      String title(List<int> notes, NoteNameSystem system) =>
          FirstChordGuide.forNotes(notes, noteNameSystem: system).title;
      expect(title([], NoteNameSystem.international), 'Tap C');
      expect(title([], NoteNameSystem.fixedDo), 'Tap Do');
      expect(
        FirstChordGuide.forNotes([
          0,
          4,
          7,
        ], noteNameSystem: NoteNameSystem.german).hint,
        'Add H to see it change.',
      );
    });

    test('do not count repeats', () {
      expect(next([0, 0, 0]), 4);
      expect(canFinish([0, 0, 0]), isFalse);
    });
  });

  group('running', () {
    late ProviderContainer container;
    const gMajor = Tonality(Tonic.g, TonalityMode.major);
    const cMajor = Tonality(Tonic.c, TonalityMode.major);

    FirstChordGuideNotifier guide() =>
        container.read(firstChordGuideActiveProvider.notifier);
    bool active() => container.read(firstChordGuideActiveProvider);

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'theory.selectedTonality': 'G|major',
      });
      final prefs = await SharedPreferences.getInstance();
      container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      container.listen(firstChordGuideProvider, (_, _) {});

      guide().start();
      for (final note in [0, 4, 7]) {
        container.read(lookupModeProvider.notifier).addNote(note);
      }
    });

    test('names the notes in C major without saving it', () {
      expect(active(), isTrue);
      expect(container.read(selectedTonalityProvider), cMajor);
    });

    test('ending it clears the notes and restores the key', () {
      guide().end();
      expect(active(), isFalse);
      expect(container.read(lookupActiveProvider), isFalse);
      expect(container.read(lookupModeProvider).pitchClasses, isEmpty);
      expect(container.read(selectedTonalityProvider), gMajor);
    });

    test('leaving note entry ends it', () {
      container.read(lookupModeProvider.notifier).exit();
      expect(active(), isFalse);
      expect(container.read(selectedTonalityProvider), gMajor);
    });

    test('a key picked while it runs is kept', () async {
      const dMajor = Tonality(Tonic.d, TonalityMode.major);
      await container
          .read(selectedTonalityProvider.notifier)
          .setTonality(dMajor);
      guide().end();
      expect(container.read(selectedTonalityProvider), dMajor);
    });
  });
}
