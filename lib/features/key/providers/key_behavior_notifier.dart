import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whatkey/whatkey.dart';

import 'package:whatchord_app/core/providers/settings_store_provider.dart';

import '../persistence/key_preferences_keys.dart';

final keyBehaviorProvider = NotifierProvider<KeyBehaviorNotifier, KeyBehavior>(
  KeyBehaviorNotifier.new,
);

/// Persisted key detection behavior preset; defaults to balanced. Changing it
/// rebuilds the detector, so detection restarts with the new memory.
class KeyBehaviorNotifier extends Notifier<KeyBehavior> {
  @override
  KeyBehavior build() {
    return ref
            .watch(settingsStoreProvider)
            .getEnum(KeyPreferencesKeys.behavior, KeyBehavior.values) ??
        KeyBehavior.balanced;
  }

  Future<void> setBehavior(KeyBehavior behavior) async {
    if (behavior == state) return;
    state = behavior;
    await ref
        .read(settingsStoreProvider)
        .setEnum(KeyPreferencesKeys.behavior, behavior);
  }
}
