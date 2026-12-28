import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/demo/demo.dart';
import 'package:whatchord_app/features/midi/midi.dart';
import 'package:whatchord_app/features/onboarding/onboarding.dart';

final settingsResetProvider = Provider<SettingsResetService>((ref) {
  return SettingsResetService(ref);
});

class SettingsResetService {
  SettingsResetService(this._ref);
  final Ref _ref;

  Future<void> resetAllToDefaults() async {
    // Exit the demo and guide first so their previews end before settings are
    // cleared.
    _ref.read(demoModeProvider.notifier).setEnabled(false);
    _ref.read(firstChordGuideActiveProvider.notifier).end();

    // Cancel any reconnect/backoff workflow before forgetting its device. This
    // immediately normalizes connection UI to "Not connected" when idle.
    final connectionState = _ref.read(midiConnectionStateProvider.notifier);
    await connectionState.cancel(reason: MidiCancelReason.settingsReset);

    await _ref.read(settingsStoreProvider).clear();
    _ref.invalidate(settingsStoreProvider);

    await connectionState.disconnect();
  }
}
