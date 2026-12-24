import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/chords/chords.dart';
import 'package:whatchord_app/features/demo/demo.dart';
import 'package:whatchord_app/features/key/key.dart';
import 'package:whatchord_app/features/scales/scales.dart';
import 'package:whatchord_app/features/theory/theory.dart';

const _cMajor = Tonality(Tonic.c, TonalityMode.major);
const _gMajor = Tonality(Tonic.g, TonalityMode.major);
const _dMajor = Tonality(Tonic.d, TonalityMode.major);

const _saved = <String, Object>{
  'app.themeMode': 'dark',
  'theory.selectedTonality': 'G|major',
  'key.autoModeEnabled': true,
  'explore.showChordMemberDegrees': false,
  'explore_scales.showScaleDegrees': true,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late ProviderContainer container;

  Map<String, Object?> stored() => {
    for (final key in prefs.getKeys()) key: prefs.get(key),
  };

  Future<void> setDemo({
    required bool enabled,
    DemoModeVariant variant = DemoModeVariant.interactive,
  }) async {
    container
        .read(demoModeProvider.notifier)
        .setEnabledFor(enabled: enabled, variant: variant);
    await pumpEventQueue();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues(_saved);
    prefs = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    container.listen(keyModeProvider, (_, _) {});
  });

  test('the tour shows its own key without saving it', () async {
    await setDemo(enabled: true);

    expect(container.read(selectedTonalityProvider), _cMajor);
    expect(stored(), _saved);
  });

  test('leaving the tour restores the key and automatic detection', () async {
    await setDemo(enabled: true);
    await setDemo(enabled: false);

    expect(container.read(selectedTonalityProvider), _gMajor);
    expect(container.read(keyModeProvider), KeyMode.auto);
    expect(stored(), _saved);
  });

  test('a key picked during the tour is kept', () async {
    await setDemo(enabled: true);
    await container
        .read(selectedTonalityProvider.notifier)
        .setTonality(_dMajor);
    expect(container.read(keyModeProvider), KeyMode.manual);

    container.read(demoSequenceProvider.notifier).next();
    container.read(demoModeProvider.notifier).applyCurrentStep();
    expect(container.read(selectedTonalityProvider), _cMajor);

    await setDemo(enabled: false);
    expect(container.read(selectedTonalityProvider), _dMajor);
    expect(prefs.getString('theory.selectedTonality'), 'D|major');
  });

  test('screenshot steps save nothing', () async {
    await setDemo(enabled: true, variant: DemoModeVariant.screenshot);
    for (final _ in DemoSequenceNotifier.screenshotSteps) {
      container.read(demoSequenceProvider.notifier).next();
      container.read(demoModeProvider.notifier).applyCurrentStep();
      expect(stored(), _saved);
    }

    await setDemo(enabled: false, variant: DemoModeVariant.screenshot);
    expect(container.read(appThemeModeProvider), ThemeMode.dark);
    expect(container.read(exploreChordMemberDegreesProvider), isFalse);
    expect(container.read(showScaleDegreesProvider), isTrue);
  });
}
