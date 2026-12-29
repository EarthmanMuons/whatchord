import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/key/key.dart';
import 'package:whatchord_app/features/links/links.dart';
import 'package:whatchord_app/features/lookup/lookup.dart';
import 'package:whatchord_app/features/midi/midi.dart';
import 'package:whatchord_app/features/onboarding/onboarding.dart';
import 'package:whatchord_app/features/theory/theory.dart';

const _cMajor = Tonality(Tonic.c, TonalityMode.major);
const _eFlatMajor = Tonality(Tonic.eFlat, TonalityMode.major);

class _FakeLinks implements DeepLinkService {
  final links = StreamController<Uri>.broadcast();

  Uri? initial;

  @override
  Future<Uri?> getInitialLink() async => initial;

  @override
  Stream<Uri> get uriLinkStream => links.stream;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(ProviderContainer, _FakeLinks)> open([
    Map<String, Object> stored = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(stored);
    final prefs = await SharedPreferences.getInstance();
    final service = _FakeLinks();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        midiSoundingNoteNumbersProvider.overrideWith((ref) => const <int>{}),
        deepLinkServiceProvider.overrideWithValue(service),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(service.links.close);
    container
      ..listen(keyModeProvider, (_, _) {})
      ..listen(appDeepLinkProvider, (_, _) {});
    service.links.add(
      Uri.parse('https://${ChordLink.host}/try?notes=Eb,G,Bb&key=Eb:maj'),
    );
    await pumpEventQueue();
    return (container, service);
  }

  test('the link that launched the app opens once', () async {
    SharedPreferences.setMockInitialValues(const {});
    final prefs = await SharedPreferences.getInstance();
    final link = Uri.parse(
      'https://${ChordLink.host}/try?notes=Eb,G,Bb&key=Eb:maj',
    );
    final service = _FakeLinks()..initial = link;
    addTearDown(service.links.close);
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        midiSoundingNoteNumbersProvider.overrideWith((ref) => const <int>{}),
        deepLinkServiceProvider.overrideWithValue(service),
      ],
    );
    addTearDown(container.dispose);
    var opened = 0;
    container
      ..listen(lookupModeProvider, (previous, next) {
        if (next.pitchClasses.length == 3) opened++;
      })
      ..listen(appDeepLinkProvider, (_, _) {});
    await container.read(initialLinkProvider.future);
    // The plugin reports the launch link both ways.
    service.links.add(link);
    await pumpEventQueue();

    expect(container.read(lookupModeProvider).pitchClasses, [3, 7, 10]);
    expect(opened, 1);
  });

  test('a shared chord shows its key until it is closed', () async {
    final (container, _) = await open();
    expect(container.read(selectedTonalityProvider), _eFlatMajor);
    expect(container.read(tonalityPreviewingProvider), isTrue);
    expect(container.read(keyModeProvider), KeyMode.auto);

    container.read(lookupModeProvider.notifier).exit();
    await pumpEventQueue();
    expect(container.read(selectedTonalityProvider), _cMajor);
    expect(container.read(tonalityPreviewingProvider), isFalse);
    expect(container.read(keyModeProvider), KeyMode.auto);
  });

  test('a shared chord leaves a chosen key alone', () async {
    final (container, _) = await open({'theory.selectedTonality': 'D|major'});
    expect(container.read(selectedTonalityProvider), _eFlatMajor);

    container.read(lookupModeProvider.notifier).exit();
    await pumpEventQueue();
    expect(container.read(selectedTonalityProvider).tonic, Tonic.d);
    expect(container.read(keyModeProvider), KeyMode.manual);
  });

  test('a shared chord takes over from the first-chord guide', () async {
    final (container, service) = await open();
    container.read(firstChordGuideActiveProvider.notifier).start();
    expect(container.read(selectedTonalityProvider), _cMajor);

    service.links.add(
      Uri.parse('https://${ChordLink.host}/try?notes=Eb,G,Bb&key=Eb:maj'),
    );
    await pumpEventQueue();
    expect(container.read(firstChordGuideActiveProvider), isFalse);
    expect(container.read(lookupModeProvider).pitchClasses, [3, 7, 10]);
    expect(container.read(selectedTonalityProvider), _eFlatMajor);
  });

  test('the guide keeps its key when it replaces a shared chord', () async {
    final (container, _) = await open();
    container.read(firstChordGuideActiveProvider.notifier).start();
    await pumpEventQueue();
    expect(container.read(selectedTonalityProvider), _cMajor);
    expect(container.read(tonalityPreviewProvider), TonalityPreview.guide);

    container.read(firstChordGuideActiveProvider.notifier).end();
    await pumpEventQueue();
    expect(container.read(tonalityPreviewingProvider), isFalse);
  });
}
