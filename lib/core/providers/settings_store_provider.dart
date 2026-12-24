import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../persistence/settings_store.dart';
import 'shared_preferences_provider.dart';

/// Watched by every setting's `build`, so invalidating it reloads them all.
final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => SettingsStore(ref.watch(sharedPreferencesProvider)),
);
