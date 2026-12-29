import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/input/input.dart';
import 'package:whatchord_app/features/midi/midi_input_source.dart';

class _Notes extends Notifier<Set<int>> {
  @override
  Set<int> build() => const {};

  void set(Set<int> notes) => state = notes;
}

final _notesProvider = NotifierProvider<_Notes, Set<int>>(_Notes.new);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('playing wakes a black screen with no page listening', () async {
    SharedPreferences.setMockInitialValues(const {});
    final prefs = await SharedPreferences.getInstance();

    fakeAsync((async) {
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          midiSoundingNoteNumbersProvider.overrideWith(
            (ref) => ref.watch(_notesProvider),
          ),
        ],
      );
      container.listen(appInputActivityProvider, (_, _) {});
      container.listen(appActivityProvider, (_, _) {});
      bool idle() => container.read(appActivityProvider).isIdle;

      async.elapse(defaultIdleAfter);
      expect(idle(), isTrue);

      container.read(_notesProvider.notifier).set({60, 64, 67});
      async.elapse(Duration.zero);
      expect(idle(), isFalse);

      container.dispose();
    });
  });
}
