import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/core/providers/settings_store_provider.dart';

import '../models/piano_view_settings.dart';
import '../persistence/piano_preferences_keys.dart';

final pianoViewSettingsProvider =
    NotifierProvider<PianoViewSettingsNotifier, PianoViewSettings>(
      PianoViewSettingsNotifier.new,
    );

class PianoViewSettingsNotifier extends Notifier<PianoViewSettings> {
  @override
  PianoViewSettings build() {
    final store = ref.watch(settingsStoreProvider);
    const defaults = PianoViewSettings.defaults();

    return PianoViewSettings(
      widthScale: PianoViewSettings.clampScale(
        store.getDouble(PianoPreferencesKeys.widthScale) ?? defaults.widthScale,
      ),
      heightScale: PianoViewSettings.clampScale(
        store.getDouble(PianoPreferencesKeys.heightScale) ??
            defaults.heightScale,
      ),
    );
  }

  Future<void> setWidthScale(double widthScale) async {
    final store = ref.read(settingsStoreProvider);
    final clamped = PianoViewSettings.clampScale(widthScale);
    if (clamped == state.widthScale) return;

    state = state.copyWith(widthScale: clamped);
    await store.setDouble(PianoPreferencesKeys.widthScale, clamped);
  }

  Future<void> setHeightScale(double heightScale) async {
    final store = ref.read(settingsStoreProvider);
    final clamped = PianoViewSettings.clampScale(heightScale);
    if (clamped == state.heightScale) return;

    state = state.copyWith(heightScale: clamped);
    await store.setDouble(PianoPreferencesKeys.heightScale, clamped);
  }

  Future<void> reset() async {
    final store = ref.read(settingsStoreProvider);

    state = const PianoViewSettings.defaults();
    await store.remove(PianoPreferencesKeys.widthScale);
    await store.remove(PianoPreferencesKeys.heightScale);
  }
}
