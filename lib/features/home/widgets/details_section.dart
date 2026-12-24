import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/demo/demo.dart';
import 'package:whatchord_app/features/input/input.dart';
import 'package:whatchord_app/features/layout/layout.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import 'analysis_secondary_results.dart';
import 'chord_ranking_details_sheet.dart';
import 'demo_mode_explanation.dart';

class DetailsSection extends ConsumerWidget {
  const DetailsSection({super.key, required this.config});

  final AppLayoutConfig config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final identity = ref.watch(heldIdentityDisplayProvider);
    final tourKeys = ref.watch(demoTourKeysProvider);

    final sectionPadding = config.tightenForStatusBar
        ? config.detailsSectionPadding.copyWith(
            top: config.analysisPadding.top,
            bottom: config.analysisPadding.bottom,
          )
        : config.detailsSectionPadding;
    final listBottomPad = config.tightenForStatusBar ? 8.0 : 12.0;

    // The tour prompt may fill a short window, except on the step that is about
    // the alternatives.
    final outlinesAlternatives = ref.watch(
      demoCurrentStepProvider.select(
        (step) => step.targets.contains(DemoTarget.alternatives),
      ),
    );
    final alternativesReserve = outlinesAlternatives ? 48.0 : 0.0;

    return Padding(
      padding: sectionPadding,
      child: LayoutBuilder(
        builder: (context, constraints) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (config.isLandscape)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: KeyedSubtree(
                    key: tourKeys.alternatives,
                    child: AnalysisSecondaryResults(
                      alignment: Alignment.topLeft,
                      textAlign: TextAlign.left,
                      alternativeGap: 6,
                      alternativePadding: EdgeInsets.only(
                        bottom: listBottomPad,
                      ),
                      textScaleMultiplier: config.alternativeTextScale,
                      showScrollbarWhenOverflow: true,
                      tappableWhenAlternativesEmpty: identity is ChordDisplay,
                      onAlternativesTap: () => unawaited(
                        showChordRankingDetailsSheet(
                          context,
                          snapshot: ChordRankingDetailsSnapshot.capture(ref),
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else
              const Spacer(),

            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: math.max(
                  0,
                  constraints.maxHeight - alternativesReserve,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Large text can need more room than a short window has.
                  const Flexible(
                    child: FadedScrollView(
                      child: DemoModeExplanation(
                        textAlign: TextAlign.left,
                        padding: EdgeInsets.fromLTRB(0, 0, 12, 8),
                      ),
                    ),
                  ),
                  InputDisplay(
                    padding: config.inputDisplayPadding,
                    visualScaleMultiplier: config.inputDisplayVisualScale,
                    lookupButtonKey: tourKeys.lookupButton,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
