import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whatchord/whatchord.dart';

import 'package:whatchord_app/core/providers/settings_store_provider.dart';

import '../persistence/theory_preferences_keys.dart';

final playingContextProvider =
    NotifierProvider<PlayingContextNotifier, PlayingContext>(
      PlayingContextNotifier.new,
    );

/// Persisted playing context; defaults to solo. Ensemble makes rootless
/// voicings eligible for implied-root readings, so the setting changes live
/// naming globally and the home screen shows an indicator while it is on.
class PlayingContextNotifier extends Notifier<PlayingContext> {
  @override
  PlayingContext build() {
    return ref
            .watch(settingsStoreProvider)
            .getEnum(
              TheoryPreferencesKeys.playingContext,
              PlayingContext.values,
            ) ??
        PlayingContext.solo;
  }

  Future<void> setContext(PlayingContext playingContext) async {
    if (playingContext == state) return;
    state = playingContext;
    await ref
        .read(settingsStoreProvider)
        .setEnum(TheoryPreferencesKeys.playingContext, playingContext);
  }
}
