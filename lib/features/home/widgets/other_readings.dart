import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/layout/layout.dart';
import 'package:whatchord_app/features/onboarding/onboarding.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import 'guide_step.dart';
import 'why_panel.dart';

/// The readout's text already starts large, so it follows the system setting
/// only part of the way.
TextScaler readoutTextScaler(BuildContext context) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5);

/// Other names for the chord being played, and its polychord reading. While the
/// first-chord guide runs, its instructions go here instead.
class OtherReadings extends ConsumerWidget {
  const OtherReadings({super.key, required this.config});

  static const lineHeight = 48.0;
  static const _maxNames = 3;

  final AppLayoutConfig config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(firstChordGuideProvider) case final guide?) {
      return GuideStep(guide: guide, config: config);
    }

    final alternatives = ref
        .watch(displayedAlternativeCandidatesProvider)
        .take(_maxNames)
        .toList();
    final polychord = ref.watch(polychordPresentationProvider);
    final noteNameSystem = ref.watch(noteNameSystemProvider);

    // A short landscape page has only one line for both.
    final short = config.isLandscape && !config.isRoomy;

    final children = [
      if (alternatives.isNotEmpty)
        _Alternatives(candidates: alternatives, config: config),
      if (polychord != null)
        Padding(
          padding: EdgeInsets.symmetric(vertical: short ? 0 : 8),
          child: PolychordAnnotation(
            presentation: polychord,
            noteNameSystem: noteNameSystem,
            textScaleMultiplier: config.readoutTextScale,
          ),
        ),
    ];

    return short
        ? Wrap(
            spacing: 24,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: children,
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          );
  }
}

class _Alternatives extends ConsumerWidget {
  const _Alternatives({required this.candidates, required this.config});

  final List<ChordCandidate> candidates;
  final AppLayoutConfig config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tonality = ref.watch(
      analysisContextProvider.select((c) => c.tonality),
    );
    final notation = ref.watch(chordNotationStyleProvider);
    final noteNameSystem = ref.watch(noteNameSystemProvider);

    final colors = ChordColors.of(context);
    final size = 28 * config.readoutTextScale;
    final names = [
      for (final candidate in candidates)
        chordSymbolSpan(
          chordSymbolDisplayParts(
            ChordSymbolBuilder.fromIdentity(
              identity: candidate.identity,
              tonality: tonality,
              notation: notation,
            ),
            noteNameSystem: noteNameSystem,
          ),
          size: size,
          colors: colors,
          airy: true,
        ),
    ];
    final spoken = [
      for (final candidate in candidates)
        ChordLongFormFormatter.format(
          identity: candidate.identity,
          tonality: tonality,
          noteNameSystem: noteNameSystem,
          accidentalStyle: ChordLongFormAccidentalStyle.plainText,
        ),
    ];

    // The open panel already compares them.
    final onTap = showsWhyPanel(ref, config)
        ? null
        : () => showWhy(context, ref, config);

    final short = config.isLandscape && !config.isRoomy;
    final scaler = readoutTextScaler(context);

    return Semantics(
      container: true,
      button: onTap != null,
      label: 'Other names: ${spoken.join(', or ')}',
      onTap: onTap,
      onTapHint: onTap == null ? null : 'Compare names',
      excludeSemantics: true,
      child: Tooltip(
        message: onTap == null ? '' : 'Compare names',
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: short ? 0 : lineHeight),
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1,
              heightFactor: 1,
              // Each name wraps whole, and the arrow follows the last one.
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: short ? 0 : 10),
                child: Wrap(
                  spacing: 18,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final (i, name) in names.indexed)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (i == 0)
                            Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: Text(
                                'or',
                                textScaler: scaler,
                                style: Theme.of(context).textTheme.titleMedium!
                                    .copyWith(
                                      fontSize: 18 * config.readoutTextScale,
                                      fontWeight: FontWeight.w400,
                                      color: cs.onSurfaceVariant,
                                    ),
                              ),
                            ),
                          Flexible(child: Text.rich(name, textScaler: scaler)),
                          if (i == names.length - 1 && onTap != null)
                            Icon(
                              Icons.chevron_right,
                              size: 22,
                              color: cs.onSurfaceVariant,
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const lineHeight = OtherReadings.lineHeight;
}
