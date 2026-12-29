import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/links/links.dart';
import 'package:whatchord_app/features/lookup/lookup.dart';
import 'package:whatchord_app/features/midi/midi.dart';
import 'package:whatchord_app/features/theory/theory.dart';

const _cMajor = Tonality(Tonic.c, TonalityMode.major);
const _gMajor = Tonality(Tonic.g, TonalityMode.major);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> ensemble(List<int> notes) async {
    SharedPreferences.setMockInitialValues(const {});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        midiSoundingNoteNumbersProvider.overrideWith((ref) => const <int>{}),
      ],
    );
    addTearDown(container.dispose);
    await container
        .read(playingContextProvider.notifier)
        .setContext(PlayingContext.ensemble);
    final lookup = container.read(lookupModeProvider.notifier)..enter();
    notes.forEach(lookup.addNote);
    return container;
  }

  ChordIdentity? name(ProviderContainer container) =>
      container.read(bestChordCandidateProvider)?.identity;

  test('a chord named in an unseen key opens under the same name', () async {
    final sender = await ensemble([0, 4, 9]);
    final inShownKey = name(sender);
    sender.read(ensembleNamingTonalityProvider.notifier).set(_gMajor);
    final sent = name(sender);
    expect(sender.read(selectedTonalityProvider), _cMajor);
    expect(sent, isNot(inShownKey));

    final seed = ChordLink.parse(sender.read(shareLinkProvider)!)!;
    final receiver = await ensemble(seed.pitchClasses);
    receiver
        .read(selectedTonalityProvider.notifier)
        .preview(seed.tonality, TonalityPreview.sharedChord);
    expect(name(receiver), sent);
  });

  test('the key on screen is shared when the name does not change', () async {
    final sender = await ensemble([2, 5, 9, 0]);
    sender.read(ensembleNamingTonalityProvider.notifier).set(_gMajor);

    final seed = ChordLink.parse(sender.read(shareLinkProvider)!)!;
    expect(seed.tonality, _cMajor);
  });
}
