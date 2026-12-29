import 'dart:async';
import 'dart:math' as math;

import 'package:auto_size_text/auto_size_text.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/layout/layout.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import 'tone_chips.dart';

enum ExploreHeaderLayout {
  /// Play and Copy beside the symbol.
  stacked,

  /// Play and Copy under the notes, for a column of its own on tablets.
  column,

  /// The notes, Play, and Copy beside the symbol.
  wide,
}

/// What is being explored: its symbol, its name in words, and its notes.
///
/// The height never depends on the chord, so sliding through options leaves
/// everything in place. Tapping the symbol plays it and holding it copies it.
class ExploreHeader extends StatefulWidget {
  const ExploreHeader({
    super.key,
    required this.config,
    required this.layout,
    required this.symbol,
    required this.semanticLabel,
    required this.name,
    required this.chips,
    required this.chipsLabel,
    required this.copyChoices,
    required this.playLabel,
    required this.onPlay,
    this.onSymbolTap,
  });

  final AppLayoutConfig config;
  final ExploreHeaderLayout layout;
  final ChordSymbolDisplayParts symbol;
  final String semanticLabel;
  final String name;
  final List<ToneChip> chips;
  final String chipsLabel;
  final List<CopyChoice> copyChoices;
  final String playLabel;
  final VoidCallback onPlay;

  /// What tapping the symbol does, where that is not to press Play.
  final VoidCallback? onSymbolTap;

  static const _symbolBoxScale = 1.04;

  static double _symbolSize(
    AppLayoutConfig config,
    ExploreHeaderLayout layout,
  ) {
    if (!config.isRoomy) return config.isLandscape ? 64 : 76;
    return switch (layout) {
          ExploreHeaderLayout.stacked => 110,
          ExploreHeaderLayout.column => 130,
          ExploreHeaderLayout.wide => 84,
        } *
        config.readoutTextScale;
  }

  static double _nameSize(AppLayoutConfig config) =>
      16 * config.readoutTextScale;

  static const _nameLineHeight = 1.2;

  /// The smallest a long name gets, which is small enough for every name.
  static double _minNameSize(AppLayoutConfig config) =>
      (24 * config.readoutTextScale).floor() / 2;

  // Names have a narrow column of their own in landscape.
  static int _nameLines(AppLayoutConfig config, ExploreHeaderLayout layout) =>
      layout == ExploreHeaderLayout.column ||
          config.isLandscape && !config.isRoomy
      ? 3
      : 2;

  /// Room for a short name at full size or a long one wrapped smaller.
  static double _nameHeight(
    BuildContext context,
    AppLayoutConfig config,
    ExploreHeaderLayout layout,
  ) {
    final scaler = _scaler(context);
    final wrapped =
        scaler.scale(_minNameSize(config)) *
        _nameLines(config, layout) *
        _nameLineHeight;
    final single = scaler.scale(_nameSize(config)) * _nameLineHeight;
    return math.max(wrapped, single).ceilToDouble() + 1;
  }

  @override
  State<ExploreHeader> createState() => _ExploreHeaderState();

  static TextScaler _scaler(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5);

  /// The height of the stacked layout.
  static double stackedHeight(BuildContext context, AppLayoutConfig config) =>
      _symbolSize(config, ExploreHeaderLayout.stacked) * _symbolBoxScale +
      _nameHeight(context, config, ExploreHeaderLayout.stacked) +
      8 +
      ToneChips.height(config.readoutTextScale);
}

class _ExploreHeaderState extends State<ExploreHeader> {
  final _playIcon = GlobalKey();

  /// Presses the Play button, so its ripple shows where the sound came from.
  void _pressPlay() =>
      Actions.invoke(_playIcon.currentContext!, const ActivateIntent());

  void _copy() =>
      unawaited(showCopyChoiceDialog(context, choices: widget.copyChoices));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ExploreHeader(:config, :layout, :chips) = widget;
    final scaler = ExploreHeader._scaler(context);
    final symbolSize = ExploreHeader._symbolSize(config, layout);

    final hero = Semantics(
      container: true,
      header: true,
      label: widget.semanticLabel,
      // Elsewhere the Play button already does this.
      hint: widget.onSymbolTap == null ? null : 'Plays the whole scale',
      onTap: widget.onSymbolTap,
      excludeSemantics: true,
      child: SizedBox(
        height: symbolSize * ExploreHeader._symbolBoxScale,
        child: GestureDetector(
          onTap: widget.onSymbolTap ?? _pressPlay,
          onLongPress: () {
            unawaited(Feedback.forLongPress(context));
            _copy();
          },
          child: ChordSymbolText(parts: widget.symbol, maxSize: symbolSize),
        ),
      ),
    );

    final nameStyle = Theme.of(context).textTheme.titleMedium!.copyWith(
      fontSize: scaler.scale(ExploreHeader._nameSize(config)),
      fontWeight: FontWeight.w500,
      height: ExploreHeader._nameLineHeight,
      color: cs.onSurface,
    );
    final nameLine = Semantics(
      container: true,
      child: SizedBox(
        height: ExploreHeader._nameHeight(context, config, layout),
        child: AutoSizeText(
          widget.name,
          maxLines: ExploreHeader._nameLines(config, layout),
          minFontSize: ExploreHeader._minNameSize(config),
          stepGranularity: 0.5,
          textScaleFactor: 1,
          style: nameStyle,
        ),
      ),
    );

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          tooltip: widget.playLabel,
          style: IconButton.styleFrom(
            foregroundColor: cs.primary,
            side: BorderSide(color: cs.primary, width: 1.5),
            // Smaller than the 48 square that takes taps.
            fixedSize: const Size.square(40),
            minimumSize: const Size.square(40),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.padded,
            visualDensity: VisualDensity.standard,
          ),
          icon: Icon(Icons.play_arrow, key: _playIcon, size: 26),
          onPressed: widget.onPlay,
        ),
        IconButton(
          tooltip: 'Copy',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          color: cs.onSurface,
          icon: const Icon(Icons.copy_outlined, size: 22),
          onPressed: _copy,
        ),
      ],
    );
    final notes = ToneChips(
      semanticLabel: widget.chipsLabel,
      chips: chips,
      scale: config.readoutTextScale,
    );
    // Lines the icons up with the edge of the page.
    Widget nudge(double dx, Widget child) =>
        Transform.translate(offset: Offset(dx, 0), child: child);

    switch (layout) {
      case ExploreHeaderLayout.stacked:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: hero),
                nudge(13, actions),
              ],
            ),
            const SizedBox(height: 4),
            nameLine,
            const SizedBox(height: 4),
            notes,
          ],
        );
      case ExploreHeaderLayout.column:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            hero,
            const SizedBox(height: 10),
            nameLine,
            const SizedBox(height: 10),
            notes,
            const SizedBox(height: 8),
            nudge(-4, actions),
          ],
        );
      case ExploreHeaderLayout.wide:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [hero, const SizedBox(height: 4), nameLine],
              ),
            ),
            const SizedBox(width: 24),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth:
                    (54 * chips.length + 4 * (chips.length - 1)) *
                    config.readoutTextScale.clamp(1, 420 / (54 * chips.length)),
              ),
              child: notes,
            ),
            const SizedBox(width: 8),
            nudge(13, actions),
          ],
        );
    }
  }
}
