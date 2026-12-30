import 'dart:async';

import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/theory/theory.dart';

class PlayingModeSection extends ConsumerWidget {
  const PlayingModeSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Playing Mode', icon: Icons.groups_outlined),

        _PlayingContextControl(
          playingContext: ref.watch(playingContextProvider),
          onChanged: (playingContext) {
            unawaited(
              ref
                  .read(playingContextProvider.notifier)
                  .setContext(playingContext),
            );
          },
        ),
      ],
    );
  }
}

class _PlayingContextControl extends StatelessWidget {
  const _PlayingContextControl({
    required this.playingContext,
    required this.onChanged,
  });

  final PlayingContext playingContext;
  final ValueChanged<PlayingContext> onChanged;

  String get _description => switch (playingContext) {
    PlayingContext.solo => 'Chords are named from exactly the notes played',
    PlayingContext.ensemble =>
      'Rootless voicings are named as if a bassist covers the root',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: LargeText.maxScale,
            child: SegmentedButton<PlayingContext>(
              segments: const <ButtonSegment<PlayingContext>>[
                ButtonSegment(
                  value: PlayingContext.solo,
                  label: Text('Solo'),
                  icon: Icon(Icons.person_outline),
                ),
                ButtonSegment(
                  value: PlayingContext.ensemble,
                  label: Text('Ensemble'),
                  icon: Icon(Icons.groups_outlined),
                ),
              ],
              selected: <PlayingContext>{playingContext},
              onSelectionChanged: (selection) {
                final next = selection.first;
                if (next != playingContext) {
                  onChanged(next);
                  unawaited(HapticFeedback.selectionClick());
                }
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
