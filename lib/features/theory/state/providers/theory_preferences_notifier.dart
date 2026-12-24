import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whatchord/whatchord.dart';

import 'package:whatchord_app/core/providers/settings_store_provider.dart';

import '../persistence/theory_preferences_keys.dart';

final chordNotationStyleProvider =
    NotifierProvider<ChordNotationStyleNotifier, ChordNotationStyle>(
      ChordNotationStyleNotifier.new,
    );

final noteNameSystemProvider =
    NotifierProvider<NoteNameSystemNotifier, NoteNameSystem>(
      NoteNameSystemNotifier.new,
    );

class ChordNotationStyleNotifier extends Notifier<ChordNotationStyle> {
  @override
  ChordNotationStyle build() {
    return ref
            .watch(settingsStoreProvider)
            .getEnum(
              TheoryPreferencesKeys.chordNotationStyle,
              ChordNotationStyle.values,
            ) ??
        ChordNotationStyle.textual;
  }

  Future<void> setStyle(ChordNotationStyle style) async {
    state = style;
    await ref
        .read(settingsStoreProvider)
        .setEnum(TheoryPreferencesKeys.chordNotationStyle, style);
  }
}

class NoteNameSystemNotifier extends Notifier<NoteNameSystem> {
  @override
  NoteNameSystem build() {
    return ref
            .watch(settingsStoreProvider)
            .getEnum(
              TheoryPreferencesKeys.noteNameSystem,
              NoteNameSystem.values,
            ) ??
        NoteNameSystem.international;
  }

  Future<void> setSystem(NoteNameSystem system) async {
    state = system;
    await ref
        .read(settingsStoreProvider)
        .setEnum(TheoryPreferencesKeys.noteNameSystem, system);
  }
}
