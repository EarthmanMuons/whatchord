import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/features/input/input.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import '../models/chord_link.dart';

/// The key on screen, unless the chord would open under another name there.
/// Ensemble mode can name chords in a key it has not shown yet.
final _linkTonalityProvider = Provider<Tonality>((ref) {
  final shown = ref.watch(selectedTonalityProvider);
  final context = ref.watch(analysisContextProvider);
  if (context.tonality == shown) return shown;

  final input = ref.watch(chordInputProvider);
  final name = ref.watch(bestChordCandidateProvider)?.identity;
  if (input == null || name == null) return shown;

  final opened = ref
      .watch(chordAnalyzerProvider)
      .analyze(
        input,
        context: AnalysisContext(
          tonality: shown,
          keySignature: context.keySignature,
          spellingPolicy: context.spellingPolicy,
          playingContext: context.playingContext,
        ),
      );
  return opened.firstOrNull?.identity == name ? shown : context.tonality;
});

/// A shareable website link for the current voicing and tonality, or null when
/// nothing is sounding (so the share affordance can disable itself).
///
/// Notes use the spelled names shown in the note chips (bass first), so a
/// recipient opening the link sees readable note names rather than MIDI numbers.
final shareLinkProvider = Provider<Uri?>((ref) {
  final notes = ref.watch(soundingNotesProvider);
  if (notes.isEmpty) return null;

  return ChordLink.build(
    orderedNoteNames: [for (final note in notes) note.label],
    tonality: ref.watch(_linkTonalityProvider),
    playingContext: ref.watch(
      analysisContextProvider.select((c) => c.playingContext),
    ),
  );
});
