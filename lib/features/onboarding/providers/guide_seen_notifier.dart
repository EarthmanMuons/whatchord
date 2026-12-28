import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/core/providers/settings_store_provider.dart';

import '../persistence/onboarding_preferences_keys.dart';

/// Whether the first-chord guide has been offered, which happens once.
final guideSeenProvider = NotifierProvider<GuideSeenNotifier, bool>(
  GuideSeenNotifier.new,
);

class GuideSeenNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref
          .watch(settingsStoreProvider)
          .getBool(OnboardingPreferencesKeys.hasSeenGuide) ??
      false;

  Future<void> markSeen() async {
    if (state) return;
    state = true;
    await ref
        .read(settingsStoreProvider)
        .setBool(OnboardingPreferencesKeys.hasSeenGuide, true);
  }
}
