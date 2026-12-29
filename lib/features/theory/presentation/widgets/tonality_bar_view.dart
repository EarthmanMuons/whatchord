import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:whatchord/whatchord.dart';

import '../../state/providers/analysis_context_provider.dart';
import '../../state/providers/theory_preferences_notifier.dart';
import 'scale_degrees.dart';
import 'tonality_picker_sheet.dart';

typedef TonalitySideSheetPresenter = void Function({
  required BuildContext context,
  required String barrierLabel,
  required WidgetBuilder builder,
});

class TonalityBarView extends ConsumerWidget {
  const TonalityBarView({
    super.key,
    required this.height,
    required this.tonality,
    required this.scaleDegreeAnalysis,
    required this.onOpenPicker,
    this.onScaleDegreesTap,
    this.horizontalInset = 16,
    this.textScaleMultiplier = 1.0,
    this.showAllDegrees = false,
    this.autoKey = false,
    this.autoKeyTonality,
    this.autoKeyUncertain = false,
    this.onEnsembleTap,
  });

  final double height;
  final Tonality tonality;
  final ScaleDegreeAnalysis? scaleDegreeAnalysis;
  final VoidCallback onOpenPicker;
  final VoidCallback? onScaleDegreesTap;
  final double horizontalInset;
  final double textScaleMultiplier;

  /// Shows every degree of the key rather than only the current one, where
  /// there is room.
  final bool showAllDegrees;

  /// Whether the key follows the playing, in which case the button shows
  /// [autoKeyTonality] (or that there is no key yet) instead of [tonality].
  /// Plain values keep this view independent of the key-detection feature.
  final bool autoKey;
  final Tonality? autoKeyTonality;
  final bool autoKeyUncertain;

  /// Invoked when the ensemble badge is tapped; typically opens the playing
  /// mode setting. The badge is not tappable when null.
  final VoidCallback? onEnsembleTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final noteNameSystem = ref.watch(noteNameSystemProvider);
    // Effective context, not the raw setting, so the badge disappears while
    // demo mode pins analysis to solo.
    final ensembleActive =
        ref.watch(analysisContextProvider.select((c) => c.playingContext)) ==
        PlayingContext.ensemble;

    final displayTonality = autoKey ? autoKeyTonality : tonality;
    final keySemanticLabel = autoKey
        ? (displayTonality == null
              ? 'Detected key: not enough evidence yet'
              : 'Detected key: '
                    '${tonalitySemanticLabel(displayTonality, noteNameSystem: noteNameSystem)}'
                    '${autoKeyUncertain ? ', uncertain' : ''}')
        : 'Key: ${tonalitySemanticLabel(tonality, noteNameSystem: noteNameSystem)}';
    final keyLabel = displayTonality == null
        ? 'No key yet'
        : '${tonalityDisplayLabel(displayTonality, noteNameSystem: noteNameSystem)}'
              '${autoKey && autoKeyUncertain ? '?' : ''}';

    final fontSize = 16.0 * textScaleMultiplier.clamp(1.0, 1.3);
    final style = Theme.of(context).textTheme.labelLarge!.copyWith(
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      color: cs.onSurface,
    );
    // Text grows with the system setting only as far as the bar's height.
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: (height - 16) / (fontSize * 1.3));

    return Material(
      color: cs.surfaceContainerLow,
      child: SizedBox(
        height: height,
        child: Padding(
          // The buttons carry their own padding up to the bar's inset.
          padding: EdgeInsets.symmetric(
            horizontal: math.max(0, horizontalInset - _buttonPadding),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final keyWidth =
                  _textWidth(context, TextSpan(text: keyLabel), style, scaler) +
                  (autoKey ? _autoMarkWidth : 0) +
                  _buttonPadding * 2;
              final room =
                  constraints.maxWidth -
                  keyWidth -
                  (ensembleActive ? _ensembleBadgeWidth : 0);

              return Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: _KeyButton(
                            label: keyLabel,
                            semanticLabel: keySemanticLabel,
                            style: style,
                            textScaler: scaler,
                            auto: autoKey,
                            onTap: onOpenPicker,
                          ),
                        ),
                        if (ensembleActive)
                          _EnsembleBadge(onTap: onEnsembleTap),
                      ],
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: math.max(room, 120)),
                    child: _ScaleButton(
                      // Degrees only mean something in the key beside them.
                      keyKnown: displayTonality == tonality,
                      analysis: scaleDegreeAnalysis,
                      mode: tonality.mode,
                      keyName: tonalitySemanticLabel(
                        tonality,
                        noteNameSystem: noteNameSystem,
                      ),
                      showAllDegrees: showAllDegrees,
                      availableWidth: room,
                      style: style,
                      textScaler: scaler,
                      textScaleMultiplier: textScaleMultiplier,
                      onTap: onScaleDegreesTap,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

const _buttonPadding = 8.0;
const _buttonHeight = 48.0;

/// One height for every button, so their highlights match.
const _buttonConstraints = BoxConstraints(
  minWidth: 48,
  minHeight: _buttonHeight,
  maxHeight: _buttonHeight,
);
const _autoMarkWidth = 28.0;
const _ensembleBadgeWidth = 48.0;
const _chevronWidth = 20.0;

/// How long a detected key takes to appear or go, along with its degrees.
const _keyFade = Duration(milliseconds: 400);

double _textWidth(
  BuildContext context,
  TextSpan span,
  TextStyle style,
  TextScaler scaler,
) {
  final painter = TextPainter(
    text: TextSpan(style: style, children: [span]),
    textDirection: Directionality.of(context),
    textScaler: scaler,
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width.ceilToDouble();
}

/// The key name, marked with a circled A while the key follows the playing.
class _KeyButton extends StatelessWidget {
  const _KeyButton({
    required this.label,
    required this.semanticLabel,
    required this.style,
    required this.textScaler,
    required this.auto,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final TextStyle style;
  final TextScaler textScaler;
  final bool auto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: semanticLabel,
      hint: 'Choose a key or detection mode.',
      onTap: onTap,
      onTapHint: 'Open key and detection settings',
      excludeSemantics: true,
      child: Tooltip(
        message: 'Choose a key or detection mode',
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: _buttonConstraints,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: _buttonPadding),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (auto)
                    const SizedBox(
                      width: _autoMarkWidth,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _AutoMark(),
                      ),
                    ),
                  Flexible(
                    child: AnimatedSwitcher(
                      duration: _keyFade,
                      layoutBuilder: (current, previous) => Stack(
                        alignment: Alignment.centerLeft,
                        children: [...previous, ?current],
                      ),
                      child: Text(
                        label,
                        key: ValueKey(label),
                        style: style,
                        textScaler: textScaler,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AutoMark extends StatelessWidget {
  const _AutoMark();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      // Centers the capital itself, which sits low in its line.
      padding: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        'A',
        textScaler: TextScaler.noScaling,
        // The inherited symbol font would set the line's height and push the
        // letter down.
        style: TextStyle(
          fontFamily: 'Inter',
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}

/// The chord's place in the key and the way into the scale. The word gives way
/// before the numeral does when space runs out.
class _ScaleButton extends StatelessWidget {
  const _ScaleButton({
    required this.keyKnown,
    required this.analysis,
    required this.mode,
    required this.keyName,
    required this.showAllDegrees,
    required this.availableWidth,
    required this.style,
    required this.textScaler,
    required this.textScaleMultiplier,
    required this.onTap,
  });

  final bool keyKnown;
  final ScaleDegreeAnalysis? analysis;
  final TonalityMode mode;
  final String keyName;
  final bool showAllDegrees;
  final double availableWidth;
  final TextStyle style;
  final TextScaler textScaler;
  final double textScaleMultiplier;
  final VoidCallback? onTap;

  /// Wide enough that the numeral and the word do not read as one label.
  static const _gap = 20.0;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final current = analysis == null
        ? null
        : CurrentScaleDegree(
            analysis: analysis!,
            maxHeight: _buttonHeight,
            textScaleMultiplier: textScaleMultiplier,
          );
    final numeralWidth = current == null ? 0.0 : current.width(context) + _gap;
    final wordWidth = _textWidth(
      context,
      const TextSpan(text: 'Scale'),
      style,
      textScaler,
    );
    final showWord =
        numeralWidth + wordWidth + _chevronWidth + _buttonPadding * 2 <=
        availableWidth;

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          // Fades with the key's name. Within a key, degrees change at once.
          child: AnimatedSwitcher(
            duration: _keyFade,
            child: KeyedSubtree(
              key: ValueKey(keyKnown),
              child: !keyKnown
                  ? const SizedBox.shrink()
                  : showAllDegrees
                  ? ScaleDegrees(
                      current: analysis,
                      mode: mode,
                      tonalityDisplayName: keyName,
                      maxHeight: _buttonHeight,
                      textScaleMultiplier: textScaleMultiplier,
                    )
                  : current ?? const SizedBox.shrink(),
            ),
          ),
        ),
        if (onTap != null) ...[
          if (showWord) ...[
            SizedBox(width: showAllDegrees ? 10 : _gap),
            Text('Scale', style: style, textScaler: textScaler, maxLines: 1),
          ],
          Icon(
            Icons.chevron_right,
            size: _chevronWidth,
            color: cs.onSurfaceVariant,
          ),
        ],
      ],
    );

    return Semantics(
      container: true,
      label: 'Scale degree',
      value: keyKnown
          ? scaleDegreeSemanticsValue(analysis, keyName: keyName)
          : 'No key yet',
      button: onTap != null,
      hint: onTap == null ? null : 'Open scale explorer',
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: onTap == null ? '' : 'Open scale explorer',
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: _buttonConstraints,
            child: Padding(
              padding: const EdgeInsets.only(left: _buttonPadding),
              child: Align(
                alignment: Alignment.centerRight,
                widthFactor: 1,
                heightFactor: 1,
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Persistent marker that ensemble analysis is on: naming changes globally in
/// that mode, and without a visible reminder a forgotten toggle reads as a
/// broken analyzer. Icon-only to spare the bar's horizontal space; tapping
/// opens the playing mode setting.
class _EnsembleBadge extends StatelessWidget {
  const _EnsembleBadge({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final badge = Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        Icons.groups_outlined,
        size: 18,
        color: cs.onSecondaryContainer,
      ),
    );

    return Tooltip(
      message: 'Ensemble mode',
      child: Semantics(
        label: 'Ensemble mode is on',
        button: onTap != null,
        onTap: onTap,
        onTapHint: onTap == null ? null : 'Open playing mode setting',
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: SizedBox(
            width: _ensembleBadgeWidth,
            height: _buttonHeight,
            child: Center(child: badge),
          ),
        ),
      ),
    );
  }
}

void openTonalityPicker(
  BuildContext context, {
  required bool useSideSheet,
  required TonalitySideSheetPresenter showSideSheet,
}) {
  if (!context.mounted) return;

  if (useSideSheet) {
    showSideSheet(
      context: context,
      barrierLabel: 'Dismiss key signature picker',
      builder: (_) => const TonalityPickerSheet(
        presentation: TonalityPickerPresentation.sideSheet,
      ),
    );
    return;
  }

  unawaited(
    Navigator.of(context, rootNavigator: true).push(
      ModalBottomSheetRoute(
        builder: (_) => const TonalityPickerSheet(),
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      ),
    ),
  );
}
