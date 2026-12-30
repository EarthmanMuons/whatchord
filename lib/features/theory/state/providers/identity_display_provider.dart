import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whatchord/whatchord.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/input/input.dart';
import 'package:whatchord_app/features/lookup/lookup.dart';

import '../../presentation/models/identity_display.dart';
import '../../presentation/services/analysis_details_formatter.dart';
import 'analysis_context_provider.dart';
import 'analysis_mode_provider.dart';
import 'chord_member_spellings_providers.dart';
import 'chord_presentation_provider.dart';
import 'displayed_chord_provider.dart';
import 'theory_preferences_notifier.dart';

final identityDisplayProvider = Provider<IdentityDisplay?>((ref) {
  final mode = ref.watch(analysisModeProvider);
  if (mode == AnalysisMode.none) return null;

  final midis = ref.watch(soundingNoteNumbersSortedProvider);
  if (midis.isEmpty) return null;

  final tonality = ref.watch(analysisContextProvider.select((c) => c.tonality));
  final noteNameSystem = ref.watch(noteNameSystemProvider);
  final keyName = tonalityDisplayLabel(
    tonality,
    noteNameSystem: noteNameSystem,
  );

  final appVersion = ref.watch(appVersionProvider).asData?.value;

  switch (mode) {
    case AnalysisMode.single:
      {
        final pc = midis.first % 12;
        final name = noteNameForPitchClass(pc, tonality: tonality);
        final displayName = noteDisplayLabel(
          name,
          noteNameSystem: noteNameSystem,
        );
        final longLabel = NoteLongFormFormatter.format(
          name,
          noteNameSystem: noteNameSystem,
        );

        return NoteDisplay(
          noteName: displayName,
          longLabel: longLabel,
          secondaryLabel: 'Note',
          debugText: analysisDetailsForNote(
            midis: midis,
            keyName: keyName,
            noteName: displayName,
            longLabel: longLabel,
            appVersion: appVersion,
          ),
        );
      }

    case AnalysisMode.dyad:
      {
        if (midis.length < 2) return null;

        final bassMidi = midis.first;
        final upperMidi = midis.last;

        final interval = IntervalFormatter.forMidiNotes(
          bassMidi: bassMidi,
          upperMidi: upperMidi,
          direction: IntervalLabelDirection.fromBass,
        );

        final spelling = ref.watch(intervalSpellingProvider);
        if (spelling == null) return null;
        String display(String name) =>
            noteDisplayLabel(name, noteNameSystem: noteNameSystem);
        final displayRoot = display(spelling.lower);

        return IntervalDisplay(
          lowerName: displayRoot,
          upperName: display(spelling.upper),
          longLabel: interval.long,
          secondaryLabel: 'Interval · above $displayRoot',
          debugText: analysisDetailsForInterval(
            midis: midis,
            keyName: keyName,
            bassMidi: bassMidi,
            upperMidi: upperMidi,
            semitones: interval.semitones,
            intervalLong: interval.long,
            fromRoot: displayRoot,
            appVersion: appVersion,
          ),
        );
      }

    case AnalysisMode.chord:
      {
        final presentation = ref.watch(chordPresentationProvider);
        if (presentation == null) return null;
        final id = presentation.identity;
        final notation = ref.watch(chordNotationStyleProvider);
        final alternatives = ref
            .watch(displayedAlternativeCandidatesProvider)
            .map(
              (c) => chordSymbolTextLabel(
                ChordSymbolBuilder.fromIdentity(
                  identity: c.identity,
                  tonality: tonality,
                  notation: notation,
                ),
                noteNameSystem: noteNameSystem,
              ),
            )
            .toList(growable: false);

        final inversion = InversionFormatter.format(id);
        final secondaryLabel = id.hasImpliedRoot ? 'rootless' : inversion;

        final qualityLabel = id.quality.label(ChordQualityLabelForm.academic);

        final extensions = [...id.extensions]
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

        final extensionLabels = extensions
            .map((e) => toGlyphAccidentals(e.shortLabel))
            .toList();
        // The notes behind the chord on screen, not those left as it is let go.
        final shownNotes = ref.watch(lookupActiveProvider)
            ? null
            : ref.watch(displayedChordProvider)?.voicing.midiNotes;
        final debugText = analysisDetailsForChord(
          midis: shownNotes ?? midis,
          keyName: keyName,
          chosenSymbol: chordSymbolTextLabel(
            presentation.symbol,
            noteNameSystem: noteNameSystem,
          ),
          longLabel: presentation.longLabel,
          rootPc: id.rootPc,
          quality: qualityLabel,
          extensions: extensionLabels,
          alternatives: alternatives,
          scaleDegreeAnalysis: presentation.scaleDegreeAnalysis,
          members: presentation.members
              .map((m) => noteDisplayLabel(m, noteNameSystem: noteNameSystem))
              .toList(),
          degrees: presentation.memberDegrees.map(toGlyphAccidentals).toList(),
          appVersion: appVersion,
          playingMode: switch (ref.watch(
            analysisContextProvider.select((c) => c.playingContext),
          )) {
            PlayingContext.solo => 'Solo',
            PlayingContext.ensemble => 'Ensemble',
          },
        );

        final nameParts = ChordLongFormFormatter.formatParts(
          identity: id,
          tonality: tonality,
          noteNameSystem: noteNameSystem,
        );

        return ChordDisplay(
          chordName: nameParts.chord,
          bassName: nameParts.bass,
          symbol: presentation.symbol,
          longLabel: presentation.longLabel,
          semanticLabel: presentation.semanticLabel,
          secondaryLabel: secondaryLabel,
          debugText: debugText,
        );
      }

    case AnalysisMode.none:
      return null;
  }
});

final heldIdentityDisplayProvider =
    NotifierProvider<HeldIdentityDisplayNotifier, IdentityDisplay?>(
      HeldIdentityDisplayNotifier.new,
    );

/// [identityDisplayProvider] with warmup continuity: while notes sound, the
/// last shown label holds until the chord is ready to display (the note to
/// interval to chord transition would otherwise flash the waiting
/// placeholder), and it clears when nothing sounds.
class HeldIdentityDisplayNotifier extends Notifier<IdentityDisplay?> {
  @override
  IdentityDisplay? build() {
    ref.listen(identityDisplayProvider, (previous, next) => _refresh());
    ref.listen(
      soundingNoteNumbersSortedProvider,
      (previous, next) => _refresh(),
    );
    return ref.read(identityDisplayProvider);
  }

  /// Deferred between passes like the displayed chord itself (the same-frame
  /// rebuild rule): listeners fire while a refresh pass may still be
  /// flushing.
  void _refresh() {
    scheduleMicrotask(() {
      if (!ref.mounted) return;
      final display = ref.read(identityDisplayProvider);
      if (display != null) {
        state = display;
        return;
      }
      if (ref.read(soundingNoteNumbersSortedProvider).isEmpty) {
        state = null;
      }
    });
  }
}

final spokenIdentityProvider =
    NotifierProvider<SpokenIdentityNotifier, IdentityDisplay?>(
      SpokenIdentityNotifier.new,
    );

/// The identity a screen reader is given: [heldIdentityDisplayProvider], but
/// moving to a new one only once it has settled, so what flashes by on screen
/// is not read out. Entered notes have no timing and are given at once.
class SpokenIdentityNotifier extends Notifier<IdentityDisplay?> {
  Timer? _timer;

  /// The note or interval that [_timer] is waiting on.
  (String, String?)? _pending;

  @override
  IdentityDisplay? build() {
    ref.onDispose(_cancel);
    ref.listen(heldIdentityDisplayProvider, (previous, next) => _refresh());
    ref.listen(analysisModeProvider, (previous, next) => _refresh());
    ref.listen(displayedChordProvider, (previous, next) => _refresh());
    ref.listen(settledChordProvider, (previous, next) => _refresh());
    _refresh();
    return null;
  }

  bool get _chordIsSettled =>
      ref.read(displayedChordProvider)?.identity ==
      ref.read(settledChordProvider)?.identity;

  void _refresh() {
    scheduleMicrotask(() {
      if (!ref.mounted) return;
      final held = ref.read(heldIdentityDisplayProvider);
      if (held == null || ref.read(lookupActiveProvider)) {
        _cancel();
        state = held;
      } else if (held is ChordDisplay) {
        _cancel();
        if (_chordIsSettled) state = held;
      } else if (ref.read(analysisModeProvider) == AnalysisMode.chord) {
        // The held label is left over from before the chord.
        _cancel();
      } else {
        _speakOnceSettled(held);
      }
    });
  }

  void _speakOnceSettled(IdentityDisplay held) {
    final key = (held.semanticLabel, held.secondaryLabel);
    if (key == _pending) return;
    _cancel();
    _pending = key;
    _timer = Timer(
      ref.read(chordStabilityMinDurationProvider),
      () => state = held,
    );
  }

  void _cancel() {
    _timer?.cancel();
    _timer = null;
    _pending = null;
  }
}
