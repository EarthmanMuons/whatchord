import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:whatkey/whatkey.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/midi/midi.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import '../models/inferred_key_state.dart';
import '../providers/inferred_key_notifier.dart';
import '../providers/key_behavior_notifier.dart';

/// Headline for the auto key view: the detected key with its calibrated
/// confidence, or a plain-language account of why there is no claim.
class AutoKeyStatus extends ConsumerWidget {
  const AutoKeyStatus({super.key});

  static const _keySize = 44.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(inferredKeyProvider);
    final noteNameSystem = ref.watch(noteNameSystemProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final displayKey = state.displayKey;
    final InlineSpan headline;
    final String detail;
    if (displayKey == null) {
      // Only live playing is listened to, not notes entered by hand.
      final connected = ref.watch(
        midiConnectionStatusProvider.select(
          (status) => status.phase == MidiConnectionPhase.connected,
        ),
      );
      headline = TextSpan(
        text: connected ? 'Listening…' : 'No key yet',
        style: theme.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: cs.onSurfaceVariant,
        ),
      );
      detail = !connected
          ? 'Connect a keyboard to detect the key as you play, or choose one '
                'in Manual.'
          : state.freshness == InferredKeyFreshness.none
          ? 'Play a few chords to detect the key.'
          : 'Not enough evidence yet. Keep playing.';
    } else {
      final tonality = displayKey.tonality;
      headline = chordSymbolSpan(
        ChordSymbolDisplayParts(
          root: noteDisplayLabel(
            tonality.tonic.label,
            noteNameSystem: noteNameSystem,
          ),
          quality: tonality.isMajor ? ' major' : ' minor',
          bass: null,
        ),
        size: _keySize,
        colors: ChordColors.of(context),
      );
      final confidence = _calibratedConfidence(
        state,
        displayKey.tonality,
        ref.watch(keyBehaviorProvider).displayTemperature,
      );
      final percent = confidence == null
          ? null
          : '${(confidence * 100).round()}% confident';
      detail = switch ((state.claim != null, state.freshness)) {
        (true, InferredKeyFreshness.fresh) => percent ?? '',
        (true, _) => '${percent ?? ''} · evidence fading',
        (false, _) => 'Uncertain · showing the last detected key',
      };
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // One height, so finding a key does not move the page.
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: MediaQuery.textScalerOf(context).scale(_keySize) * 1.1,
          ),
          child: Align(
            alignment: Alignment.bottomLeft,
            widthFactor: 1,
            heightFactor: 1,
            child: Text.rich(
              headline,
              semanticsLabel: displayKey == null
                  ? null
                  : tonalitySemanticLabel(
                      displayKey.tonality,
                      noteNameSystem: noteNameSystem,
                    ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          detail,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: cs.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  double? _calibratedConfidence(
    InferredKeyState state,
    Tonality tonality,
    double temperature,
  ) {
    final calibrated = DisplayCalibration.calibrate(
      state.ranked,
      temperature: temperature,
    );
    for (final estimate in calibrated) {
      if (estimate.tonality == tonality) return estimate.confidence;
    }
    return null;
  }
}
