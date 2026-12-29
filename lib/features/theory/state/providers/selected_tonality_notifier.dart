import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whatchord/whatchord.dart';

import 'package:whatchord_app/core/providers/settings_store_provider.dart';

import '../persistence/theory_preferences_keys.dart';

final selectedTonalityProvider =
    NotifierProvider<SelectedTonalityNotifier, Tonality>(
      SelectedTonalityNotifier.new,
    );

/// Whether the demo, the guide, or a shared chord is showing a key of its own.
final tonalityPreviewingProvider =
    NotifierProvider<TonalityPreviewingNotifier, bool>(
      TonalityPreviewingNotifier.new,
    );

class TonalityPreviewingNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(settingsStoreProvider);
    return false;
  }

  void _set(bool value) => state = value;
}

class SelectedTonalityNotifier extends Notifier<Tonality> {
  static const _defaultTonality = Tonality(Tonic.c, TonalityMode.major);

  bool _forgotten = false;

  @override
  Tonality build() {
    ref.watch(settingsStoreProvider);
    _forgotten = false;
    return _readSaved();
  }

  Tonality _readSaved() => saved() ?? _defaultTonality;

  /// The key last chosen or detected, if any.
  Tonality? saved() {
    final store = ref.read(settingsStoreProvider);
    final stored = store.getString(TheoryPreferencesKeys.selectedTonality);
    return stored == null ? null : _deserializeTonality(stored);
  }

  /// Shows [tonality] without saving it, until [endPreview].
  void preview(Tonality tonality) {
    _setPreviewing(true);
    state = tonality;
  }

  void endPreview() {
    state = _forgotten ? _defaultTonality : _readSaved();
    _setPreviewing(false);
  }

  /// Falls back to C major while no key is known, keeping the saved one for
  /// [recall].
  void forget() {
    _forgotten = true;
    if (!isPreviewing()) state = _defaultTonality;
  }

  void recall() {
    if (!_forgotten) return;
    _forgotten = false;
    if (!isPreviewing()) state = _readSaved();
  }

  /// Whether the current tonality only stands in for a missing key.
  bool isForgotten() => _forgotten;

  /// Whether the current tonality is a [preview] nobody chose.
  bool isPreviewing() => ref.read(tonalityPreviewingProvider);

  void _setPreviewing(bool value) =>
      ref.read(tonalityPreviewingProvider.notifier)._set(value);

  Future<void> setTonality(Tonality tonality) async {
    _setPreviewing(false);
    _forgotten = false;
    state = tonality;
    final store = ref.read(settingsStoreProvider);
    await store.setString(
      TheoryPreferencesKeys.selectedTonality,
      _serializeTonality(tonality),
    );
  }

  String _serializeTonality(Tonality tonality) =>
      '${tonality.tonic.label}|${tonality.mode.name}';

  Tonality? _deserializeTonality(String value) {
    final parts = value.split('|');
    if (parts.length != 2) return null;

    final tonicLabel = parts[0].trim();
    if (tonicLabel.isEmpty) return null;

    final mode = TonalityMode.values.asNameMap()[parts[1]];
    if (mode == null) return null;

    final tonic = Tonic.tryFromLabel(tonicLabel);
    if (tonic == null) return null;

    return Tonality(tonic, mode);
  }
}
