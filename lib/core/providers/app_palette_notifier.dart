import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_palette.dart';
import '../persistence/core_preferences_keys.dart';
import 'settings_store_provider.dart';

final appPaletteProvider = NotifierProvider<AppPaletteNotifier, AppPalette>(
  AppPaletteNotifier.new,
);

class AppPaletteNotifier extends Notifier<AppPalette> {
  @override
  AppPalette build() {
    return ref
            .watch(settingsStoreProvider)
            .getEnum(CorePreferencesKeys.appPalette, AppPalette.values) ??
        AppPalette.blue;
  }

  Future<void> setPalette(AppPalette palette) async {
    state = palette;
    await ref
        .read(settingsStoreProvider)
        .setEnum(CorePreferencesKeys.appPalette, palette);
  }
}
