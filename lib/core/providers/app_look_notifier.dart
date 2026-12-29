import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_look.dart';
import '../persistence/core_preferences_keys.dart';
import 'settings_store_provider.dart';

final appLookProvider = NotifierProvider<AppLookNotifier, AppLook>(
  AppLookNotifier.new,
);

class AppLookNotifier extends Notifier<AppLook> {
  @override
  AppLook build() {
    ref.watch(settingsStoreProvider);
    return _readSaved();
  }

  AppLook _readSaved() =>
      ref
          .read(settingsStoreProvider)
          .getEnum(CorePreferencesKeys.themeMode, AppLook.values) ??
      AppLook.system;

  /// Shows [look] without saving it, until [endPreview].
  void preview(AppLook look) => state = look;

  void endPreview() => state = _readSaved();

  Future<void> setLook(AppLook look) async {
    state = look;
    await ref
        .read(settingsStoreProvider)
        .setEnum(CorePreferencesKeys.themeMode, look);
  }
}
