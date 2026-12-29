import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whatchord/whatchord.dart';

import 'package:whatchord_app/features/demo/demo.dart';

import 'ensemble_naming_tonality_provider.dart';
import 'playing_context_notifier.dart';
import 'selected_key_signature_provider.dart';
import 'selected_tonality_notifier.dart';

final analysisContextProvider = Provider<AnalysisContext>((ref) {
  final tonality = ref.watch(selectedTonalityProvider);
  final keySignature = ref.watch(selectedKeySignatureProvider);

  final spellingPolicy = NoteSpellingPolicy(
    preferFlats: keySignature.prefersFlats,
  );

  // Demo sequences and the first-chord guide are authored as solo voicings;
  // pinning them keeps the scripted chords stable regardless of the user's
  // playing-context setting.
  final preview = ref.watch(tonalityPreviewProvider);
  final playingContext =
      ref.watch(demoModeProvider) || preview == TonalityPreview.guide
      ? PlayingContext.solo
      : ref.watch(playingContextProvider);

  // Ensemble identity follows the internal naming key when one is standing;
  // keySignature and spellingPolicy stay with the selected key so visible
  // spelling never contradicts the key display (decision 3 in
  // research/whatkey-local/log/2026-07-26-09). A previewed key overrides it, so
  // that a shared chord gets the name it was shared with.
  final namingTonality =
      playingContext == PlayingContext.ensemble && preview == null
      ? ref.watch(ensembleNamingTonalityProvider)
      : null;

  return AnalysisContext(
    tonality: namingTonality ?? tonality,
    keySignature: keySignature,
    spellingPolicy: spellingPolicy,
    playingContext: playingContext,
  );
});
