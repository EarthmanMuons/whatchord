import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/core/providers/shared_preferences_provider.dart';

import '../persistence/scale_preferences_keys.dart';

final showScaleDegreesProvider =
    NotifierProvider<ShowScaleDegreesNotifier, bool>(
      ShowScaleDegreesNotifier.new,
    );

class ShowScaleDegreesNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(sharedPreferencesProvider);
    return _readSaved();
  }

  bool _readSaved() =>
      ref
          .read(sharedPreferencesProvider)
          .getBool(ScalePreferencesKeys.showScaleDegrees) ??
      false;

  /// Shows [showDegrees] without saving it, until [endPreview].
  void preview({required bool showDegrees}) => state = showDegrees;

  void endPreview() => state = _readSaved();

  Future<void> setShowDegrees(bool showDegrees) async {
    state = showDegrees;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(ScalePreferencesKeys.showScaleDegrees, showDegrees);
  }
}
