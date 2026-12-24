import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whatchord/whatchord.dart';

import 'package:whatchord_app/features/input/input.dart';
import 'package:whatchord_app/features/lookup/lookup.dart';

import 'analysis_context_provider.dart';
import 'chord_candidates_providers.dart';
import 'chord_input_provider.dart';

/// How long an identity must persist to count as real, shared by chord
/// history capture and the settled chord so that screen readers, history, and
/// key detection agree on what a chord is
/// (research/performed-input/log/2026-07-28-06).
final chordStabilityMinDurationProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 200),
);

/// How long the display waits after a press, so that the notes of one chord
/// arrive together (docs/design/latency-targets.md).
final chordPressSettleProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 25),
);

/// Clock behind chord display timing; injectable for tests.
final displayedChordClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// The analyzed frame feeding the displayed and settled chords. Unlike history capture, demo
/// playback is included (the demo showcases the real display experience);
/// lookup stays out because manual pad entry has no timing dimension and
/// bypasses both.
final displayFrameProvider = Provider<CaptureFrame?>((ref) {
  if (ref.watch(lookupActiveProvider)) return null;

  final candidates = ref.watch(chordCandidatesProvider);
  if (candidates.isEmpty) return null;

  final input = ref.watch(chordInputProvider);
  final voicing = ref.watch(observedVoicingProvider);
  if (input == null || voicing == null) return null;

  final tonality = ref.watch(analysisContextProvider.select((c) => c.tonality));
  final playingContext = ref.watch(
    analysisContextProvider.select((c) => c.playingContext),
  );

  return CaptureFrame(
    input: input,
    voicing: voicing,
    candidates: [
      candidates.first,
      ...ChordCandidateRanking.alternatives(candidates),
    ],
    tonality: tonality,
    playingContext: playingContext,
  );
});

final settledChordProvider =
    NotifierProvider<SettledChordNotifier, CaptureFrame?>(
      SettledChordNotifier.new,
    );

/// The chord by the same segmentation judgment as chord history, which is what
/// a screen reader is told: a chord settles once its identity has survived
/// [chordStabilityMinDurationProvider], the previous chord holds while a
/// challenger is pending, and it clears when nothing eligible sounds. Measured
/// frontier: research/performed-input/log/2026-07-27-15 and 2026-07-28-02.
class SettledChordNotifier extends Notifier<CaptureFrame?> {
  late ChordEventSegmenter _segmenter;
  Timer? _timer;

  @override
  CaptureFrame? build() {
    _segmenter = ChordEventSegmenter(
      minChordDuration: ref.watch(chordStabilityMinDurationProvider),
    );
    ref.onDispose(_cancelTimer);
    ref.listen(
      displayFrameProvider,
      (previous, next) => _onFrame(next),
      fireImmediately: true,
    );
    return null;
  }

  void _onFrame(CaptureFrame? frame) {
    _segmenter.onFrame(frame, _now());
    // Frames arrive inside provider notifications while a refresh pass may
    // still be flushing; writing state synchronously re-dirties providers
    // that already rebuilt in that pass (Riverpod's same-frame rebuild
    // assertion), so land the display write between passes
    // (KeyModeNotifier._adopt pattern).
    scheduleMicrotask(() {
      if (!ref.mounted) return;
      final now = _now();
      _publish(now);
      _reschedule(now);
    });
  }

  DateTime _now() => ref.read(displayedChordClockProvider)();

  /// The active chord once old enough; holds the previous stable chord while
  /// a newer identity is still proving itself, and clears on silence.
  void _publish(DateTime now) {
    final active = _segmenter.active;
    final since = _segmenter.activeSince;
    if (active == null || since == null) {
      state = null;
      return;
    }
    final minDuration = ref.read(chordStabilityMinDurationProvider);
    if (now.difference(since) >= minDuration) {
      state = active;
    }
  }

  /// Wakes when the pending challenger resolves or the warming-up active
  /// chord becomes displayable, whichever comes first; without it, both
  /// transitions would wait for the next input change.
  void _reschedule(DateTime now) {
    _cancelTimer();
    final minDuration = ref.read(chordStabilityMinDurationProvider);
    final since = _segmenter.activeSince;
    final warmupDeadline = since != null && !identical(state, _segmenter.active)
        ? since.add(minDuration)
        : null;
    final pendingDeadline = _segmenter.pendingDeadline;
    final deadline = switch ((warmupDeadline, pendingDeadline)) {
      (null, null) => null,
      (final w?, null) => w,
      (null, final p?) => p,
      (final w?, final p?) => w.isBefore(p) ? w : p,
    };
    if (deadline == null) return;
    _timer = Timer(deadline.difference(now), () {
      _timer = null;
      final at = _now();
      _segmenter.resolveDue(at);
      _publish(at);
      _reschedule(at);
    });
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }
}

final displayedChordProvider =
    NotifierProvider<DisplayedChordNotifier, CaptureFrame?>(
      DisplayedChordNotifier.new,
    );

/// The chord on screen, which follows the player's hands more closely than
/// [settledChordProvider].
///
/// Pressing a note is deliberate, so its chord shows after
/// [chordPressSettleProvider]. Letting go unevenly spells chords nobody meant,
/// so what remains shows only after [chordStabilityMinDurationProvider],
/// unless a note was pressed within that time: old notes often lift just after
/// the new chord lands.
class DisplayedChordNotifier extends Notifier<CaptureFrame?> {
  CaptureFrame? _latest;
  Set<int> _notes = const {};
  DateTime? _pressedAt;
  Timer? _timer;
  DateTime? _deadline;

  @override
  CaptureFrame? build() {
    _latest = null;
    _notes = const {};
    _pressedAt = null;
    ref.onDispose(_cancelTimer);
    ref.listen(
      displayFrameProvider,
      (previous, next) => _onFrame(next),
      fireImmediately: true,
    );
    return null;
  }

  void _onFrame(CaptureFrame? frame) {
    final previous = _latest;
    _latest = frame;

    if (frame == null) {
      _notes = const {};
      _pressedAt = null;
      _cancelTimer();
      // Between provider passes, as in SettledChordNotifier.
      scheduleMicrotask(() {
        if (ref.mounted && _latest == null) state = null;
      });
      return;
    }

    final now = ref.read(displayedChordClockProvider)();
    final notes = ref.read(soundingNoteNumbersProvider);
    final pressed = !_notes.containsAll(notes);
    _notes = notes;
    if (pressed) _pressedAt = now;

    final quick = ref.read(chordPressSettleProvider);
    final slow = ref.read(chordStabilityMinDurationProvider);
    final pressedAt = _pressedAt;
    if (pressedAt != null && now.difference(pressedAt) < slow) {
      // The first deadline stands, so steady playing cannot postpone it.
      final deadline = now.add(quick);
      if (_deadline == null || deadline.isBefore(_deadline!)) {
        _showAt(deadline, now);
      }
    } else if (_deadline == null || frame.identity != previous?.identity) {
      _showAt(now.add(slow), now);
    }
  }

  void _showAt(DateTime deadline, DateTime now) {
    _cancelTimer();
    _deadline = deadline;
    _timer = Timer(deadline.difference(now), () {
      _cancelTimer();
      state = _latest;
    });
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
    _deadline = null;
  }
}

/// The displayed chord's chosen candidate: [displayedChordProvider] for live
/// play, the raw ranking for lookup's untimed manual entry.
final displayedBestCandidateProvider = Provider<ChordCandidate?>((ref) {
  if (ref.watch(lookupActiveProvider)) {
    return ref.watch(bestChordCandidateProvider);
  }
  return ref.watch(displayedChordProvider)?.candidates.first;
});

/// The displayed chord's surfaced near-tie alternatives, mirroring
/// [displayedBestCandidateProvider]'s source.
final displayedAlternativeCandidatesProvider = Provider<List<ChordCandidate>>((
  ref,
) {
  if (ref.watch(lookupActiveProvider)) {
    return ref.watch(alternativeChordCandidatesProvider);
  }
  final frame = ref.watch(displayedChordProvider);
  if (frame == null || frame.candidates.length < 2) {
    return const <ChordCandidate>[];
  }
  return frame.candidates.sublist(1);
});
