import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/key/key.dart';
import 'package:whatchord_app/features/links/links.dart';
import 'package:whatchord_app/features/lookup/lookup.dart';
import 'package:whatchord_app/features/midi/midi.dart';
import 'package:whatchord_app/features/theory/theory.dart';

const _cMajor = Tonality(Tonic.c, TonalityMode.major);
const _eFlatMajor = Tonality(Tonic.eFlat, TonalityMode.major);

class _FakeLinks implements DeepLinkService {
  final links = StreamController<Uri>.broadcast();

  @override
  Future<Uri?> getInitialLink() async => null;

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
}
