import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/features/theory/theory.dart';

import 'inferred_key_notifier.dart';
import 'key_mode_notifier.dart';

/// Whether the key on screen follows the playing. A previewed key does not.
final keyFollowsPlayingProvider = Provider<bool>(
  (ref) =>
      ref.watch(keyModeProvider) == KeyMode.auto &&
      !ref.watch(tonalityPreviewingProvider),
);

/// The key named on screen, or null while there is none.
///
/// A detected key shows as soon as it is claimed, so this can be ahead of
/// [selectedTonalityProvider], which waits for the claim to hold before chords
/// are named in it.
final shownTonalityProvider = Provider<Tonality?>(
  (ref) => ref.watch(keyFollowsPlayingProvider)
      ? ref.watch(inferredKeyProvider.select((s) => s.displayKey?.tonality))
      : ref.watch(selectedTonalityProvider),
);
