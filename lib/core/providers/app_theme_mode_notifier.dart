import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../persistence/core_preferences_keys.dart';
import 'settings_store_provider.dart';

final appThemeModeProvider = NotifierProvider<AppThemeModeNotifier, ThemeMode>(
  AppThemeModeNotifier.new,
);

class AppThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    ref.watch(settingsStoreProvider);
    return _readSaved();
  }

  ThemeMode _readSaved() =>
      ref
          .read(settingsStoreProvider)
          .getEnum(CorePreferencesKeys.themeMode, ThemeMode.values) ??
      ThemeMode.system;

  /// Shows [mode] without saving it, until [endPreview].
  void preview(ThemeMode mode) => state = mode;

  void endPreview() => state = _readSaved();

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await ref
        .read(settingsStoreProvider)
        .setEnum(CorePreferencesKeys.themeMode, mode);
  }
}
