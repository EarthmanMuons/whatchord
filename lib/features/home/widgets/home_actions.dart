import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/explore/explore.dart';
import 'package:whatchord_app/features/input/input.dart';
import 'package:whatchord_app/features/layout/layout.dart';
import 'package:whatchord_app/features/onboarding/onboarding.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import 'why_panel.dart';

/// What can be done with the chord. The row holds still: Explore is always on
/// the left, and Why appears on the right once notes are played.
class HomeActions extends ConsumerWidget {
  const HomeActions({super.key, required this.config});

  final AppLayoutConfig config;

  static const _gap = 20.0;
  static const _buttonPadding = 8.0;

  /// A button's width besides its word: the icon, the gap, and the padding.
  static const _buttonChrome = 36.0 + _buttonPadding * 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasChord = ref.watch(heldIdentityDisplayProvider) is ChordDisplay;
    final idle = ref.watch(playPromptVisibleProvider);
    final panelOpen = showsWhyPanel(ref, config);
    final seed = ref.watch(exploreSeedIdentityProvider);

    final style = Theme.of(context).textTheme.labelLarge!.copyWith(
      fontSize: 16 * math.min(config.readoutTextScale, 1.15),
      fontWeight: FontWeight.w600,
    );

    // The guide's one button takes this row, so nothing shifts when it appears.
    if (ref.watch(firstChordGuideProvider) case final guide?) {
      final short = config.isLandscape && !config.isRoomy;
      return Align(
        alignment: Alignment.centerLeft,
        child: FadeIn(
          visible: guide.canFinish,
          child: FilledButton(
            onPressed: ref.read(firstChordGuideActiveProvider.notifier).end,
            style: FilledButton.styleFrom(
              // Slimmer than the 48 high area that takes taps.
              minimumSize: Size(48, short ? 36 : 40),
              tapTargetSize: MaterialTapTargetSize.padded,
              visualDensity: VisualDensity.standard,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              textStyle: style,
            ),
            child: Text(
              'Start playing',
              maxLines: 1,
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: short ? 1.3 : double.infinity),
            ),
          ),
        ),
      );
    }

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: LargeText.maxScale,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showWords =
              _wordWidth(context, 'Explore', style) +
                  _wordWidth(context, 'Why', style) +
                  _buttonChrome * 2 +
                  _gap <=
              constraints.maxWidth;

          return Row(
            children: [
              _ActionButton(
                icon: const Icon(Icons.dashboard_customize_outlined),
                word: 'Explore',
                tooltip: 'Explore chords',
                showWord: showWords,
                style: style,
                onPressed: () => unawaited(
                  Navigator.of(context)
                      .push(ExplorePage.route(seedIdentity: seed)),
                ),
              ),
              const Spacer(),
              FadeIn(
                visible: !panelOpen && (hasChord || !idle),
                dimmed: !hasChord,
                child: _ActionButton(
                  icon: const Icon(Icons.help_outline),
                  word: 'Why',
                  iconLast: true,
                  tooltip: 'Why this chord?',
                  showWord: showWords,
                  style: style,
                  onPressed: hasChord
                      ? () => showWhy(context, ref, config)
                      : null,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  double _wordWidth(BuildContext context, String word, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: word, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.word,
    this.tooltip,
    this.iconLast = false,
    required this.showWord,
    required this.style,
    required this.onPressed,
  });

  final Widget icon;
  final String word;
  final String? tooltip;

  /// Puts the icon after the word, for a button on the right edge.
  final bool iconLast;
  final bool showWord;
  final TextStyle style;
  final VoidCallback? onPressed;

  static double _iconScale(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final label = tooltip ?? word;

    // The padding hangs past the row, so each icon meets its edge. The last one
    // centers over the larger icon in the row below.
    return Transform.translate(
      offset: Offset(iconLast ? 6 : -HomeActions._buttonPadding, 0),
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: cs.onSurface,
            // The row fades the whole button instead.
            disabledForegroundColor: cs.onSurface,
            iconSize: showWord ? 20 * _iconScale(context) : 26,
            minimumSize: const Size.square(48),
            padding: const EdgeInsets.symmetric(
              horizontal: HomeActions._buttonPadding,
            ),
            textStyle: style,
          ),
          child: Semantics(
            label: label,
            excludeSemantics: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showWord && iconLast) ...[
                  Text(word, maxLines: 1),
                  const SizedBox(width: 8),
                ],
                IconTheme.merge(
                  data: IconThemeData(color: cs.primary),
                  child: icon,
                ),
                if (showWord && !iconLast) ...[
                  const SizedBox(width: 8),
                  Text(word, maxLines: 1),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
