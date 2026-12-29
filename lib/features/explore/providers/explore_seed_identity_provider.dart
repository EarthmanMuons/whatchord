import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/features/theory/theory.dart';

/// The chord Explore starts from: the one on screen, which can trail the notes
/// by a moment as they are released.
final exploreSeedIdentityProvider = Provider<ChordIdentity>((ref) {
  final currentChordIdentity =
      ref.watch(displayedBestCandidateProvider.select((c) => c?.identity)) ??
      ref.watch(bestChordCandidateProvider.select((c) => c?.identity));
  final input = ref.watch(chordInputProvider);
  final tonality = ref.watch(selectedTonalityProvider);

  return buildSeedIdentity(
    input: input,
    tonality: tonality,
    currentChordIdentity: currentChordIdentity,
  );
});
