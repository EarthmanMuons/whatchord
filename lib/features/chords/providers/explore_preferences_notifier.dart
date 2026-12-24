import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/core/providers/settings_store_provider.dart';

import '../persistence/explore_preferences_keys.dart';

final exploreChordMemberDegreesProvider =
    NotifierProvider<ExploreMemberDegreesNotifier, bool>(
      ExploreMemberDegreesNotifier.new,
    );

class ExploreMemberDegreesNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(settingsStoreProvider);
    return _readSaved();
  }

  bool _readSaved() =>
      ref
          .read(settingsStoreProvider)
          .getBool(ExplorePreferencesKeys.showChordMemberDegrees) ??
      false;

  /// Shows [showDegrees] without saving it, until [endPreview].
  void preview({required bool showDegrees}) => state = showDegrees;

  void endPreview() => state = _readSaved();

  Future<void> setShowDegrees(bool showDegrees) async {
    state = showDegrees;
    final store = ref.read(settingsStoreProvider);
    await store.setBool(
      ExplorePreferencesKeys.showChordMemberDegrees,
      showDegrees,
    );
  }
}
