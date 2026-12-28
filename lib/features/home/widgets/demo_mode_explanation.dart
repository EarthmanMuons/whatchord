import 'dart:async';

import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/features/demo/demo.dart';

/// The current tour step's text between arrows to the other steps.
class DemoModeExplanation extends ConsumerWidget {
  const DemoModeExplanation({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final touring =
        ref.watch(demoModeProvider) &&
        ref.watch(demoModeVariantProvider) == DemoModeVariant.interactive;
    final prompt = ref.watch(
      demoCurrentStepProvider.select((step) => step.promptText),
    );
    if (!touring || prompt == null || prompt.isEmpty) {
      return const SizedBox.shrink();
    }

    final index = ref.watch(demoSequenceProvider.select((s) => s.index));
    final last = ref.watch(demoStepsProvider).length - 1;
    final theme = Theme.of(context);

    void step(void Function(DemoSequenceNotifier notifier) move) {
      move(ref.read(demoSequenceProvider.notifier));
      ref.read(demoModeProvider.notifier).applyCurrentStep();
      unawaited(HapticFeedback.selectionClick());
    }

    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Previous tour step',
          onPressed: index > 0 ? () => step((n) => n.prev()) : null,
        ),
        Expanded(
          child: Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              prompt,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          tooltip: 'Next tour step',
          onPressed: index < last ? () => step((n) => n.next()) : null,
        ),
      ],
    );
  }
}
