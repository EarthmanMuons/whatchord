import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/input/input.dart';
import 'package:whatchord_app/features/layout/layout.dart';
import 'package:whatchord_app/features/onboarding/onboarding.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import '../providers/why_panel_notifier.dart';
import 'analysis_details_sheet.dart';
import 'chord_ranking_details_sheet.dart';

/// Whether the main page has the [WhyPanel] on it. The first-chord guide keeps
/// the page to itself.
bool showsWhyPanel(WidgetRef ref, AppLayoutConfig config) =>
    config.isRoomy &&
    ref.watch(whyPanelOpenProvider) &&
    !ref.watch(firstChordGuideActiveProvider);

/// Explains the current chord, in the page's panel where there is room for one
/// and otherwise in a sheet.
void showWhy(BuildContext context, WidgetRef ref, AppLayoutConfig config) {
  unawaited(
    config.isRoomy
        ? ref.read(whyPanelOpenProvider.notifier).setOpen(open: true)
        : showChordRankingDetailsSheet(
            context,
            snapshot: ChordRankingDetailsSnapshot.capture(ref),
          ),
  );
}

/// Explains each chord as it is played.
class WhyPanel extends ConsumerStatefulWidget {
  const WhyPanel({
    super.key,
    required this.color,
    required this.horizontalPadding,
    this.columns = 1,
  });

  final Color color;
  final EdgeInsets horizontalPadding;
  final int columns;

  @override
  ConsumerState<WhyPanel> createState() => _WhyPanelState();
}

class _WhyPanelState extends ConsumerState<WhyPanel> {
  List<ExplainedCandidate> _last = const [];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final identity = ref.watch(heldIdentityDisplayProvider);
    final ranked = ref.watch(rankedChordCandidateDebugProvider);
    if (ranked.isNotEmpty) _last = ranked;
    // The page holds its chord while the next one settles, so hold this too.
    final candidates = identity is ChordDisplay
        ? _last
        : const <ExplainedCandidate>[];
    final idle = ref.watch(playPromptVisibleProvider);

    return Material(
      color: widget.color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: widget.horizontalPadding.copyWith(top: 8),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Why this chord?',
                      textScaler: MediaQuery.textScalerOf(context)
                          .clamp(maxScaleFactor: 1.4),
                      style: theme.textTheme.titleLarge!.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                // Lines the icon up with the edge of the text.
                Transform.translate(
                  offset: const Offset(12, 0),
                  child: IconButton(
                    tooltip: 'Hide',
                    onPressed: () => unawaited(
                      ref
                          .read(whyPanelOpenProvider.notifier)
                          .setOpen(open: false),
                    ),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: candidates.isNotEmpty
                ? ChordRankingDetails(
                    candidates: candidates,
                    tonality: ref.watch(
                      analysisContextProvider.select((c) => c.tonality),
                    ),
                    notation: ref.watch(chordNotationStyleProvider),
                    noteNameSystem: ref.watch(noteNameSystemProvider),
                    fadeColor: widget.color,
                    padding: widget.horizontalPadding,
                    columns: widget.columns,
                    inPanel: true,
                    footer: TextButton(
                      onPressed: () => unawaited(
                        showAnalysisDetailsSheet(context, identity: identity!),
                      ),
                      child: const Text('Analysis details'),
                    ),
                  )
                : Padding(
                    padding: widget.horizontalPadding,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: FadeIn(
                        visible: idle,
                        child: Text(
                          'Play a chord to see how it got its name.',
                          style: theme.textTheme.bodyLarge!.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
