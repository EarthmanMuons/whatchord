import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/core/providers/settings_store_provider.dart';

import '../persistence/home_preferences_keys.dart';

/// Whether tablets keep the explanation of the chord open on the main page.
final whyPanelOpenProvider = NotifierProvider<WhyPanelNotifier, bool>(
  WhyPanelNotifier.new,
);

class WhyPanelNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref
          .watch(settingsStoreProvider)
          .getBool(HomePreferencesKeys.whyPanelOpen) ??
      true;

  Future<void> setOpen({required bool open}) async {
    state = open;
    await ref
        .read(settingsStoreProvider)
        .setBool(HomePreferencesKeys.whyPanelOpen, open);
  }
}
