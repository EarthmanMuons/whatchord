import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/features/demo/demo.dart';
import 'package:whatchord_app/features/lookup/lookup.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import '../first_chord_guide.dart';

/// Whether the first-chord guide is running.
final firstChordGuideActiveProvider =
    NotifierProvider<FirstChordGuideNotifier, bool>(
      FirstChordGuideNotifier.new,
    );

/// The guide's current step, or null while it is not running.
final firstChordGuideProvider = Provider<FirstChordGuide?>((ref) {
  if (!ref.watch(firstChordGuideActiveProvider)) return null;
  return FirstChordGuide.forNotes(
    ref.watch(lookupModeProvider.select((s) => s.pitchClasses)),
    noteNameSystem: ref.watch(noteNameSystemProvider),
  );
});

/// Runs the guide on top of note entry, in C major so its notes are named as
/// it says. Leaving note entry for any reason ends it.
class FirstChordGuideNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.listen(lookupModeProvider, (_, next) {
      if (!next.active) _end();
    });
    return false;
  }

  void start() {
    ref.read(demoModeProvider.notifier).setEnabled(false);
    ref.read(lookupModeProvider.notifier)
      ..enter()
      ..clear();
    ref
        .read(selectedTonalityProvider.notifier)
        .preview(
          const Tonality(Tonic.c, TonalityMode.major),
          TonalityPreview.guide,
        );
    state = true;
  }

  /// Ends the guide and leaves note entry.
  void end() {
    if (!state) return;
    _end();
    ref.read(lookupModeProvider.notifier).exit();
  }

  /// Ends the guide but leaves note entry open, for a chord that takes over.
  void yieldToChord() => _end();

  void _end() {
    if (!state) return;
    state = false;
    ref
        .read(selectedTonalityProvider.notifier)
        .endPreview(TonalityPreview.guide);
  }
}
