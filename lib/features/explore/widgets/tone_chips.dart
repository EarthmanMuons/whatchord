import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';

import '../services/tone_pairing.dart';

class ToneChip {
  const ToneChip({
    required this.pitchClass,
    required this.note,
    required this.degree,
    required this.semanticLabel,
    this.playing = false,
    this.outlined = false,
  });

  final int pitchClass;
  final String note;
  final String degree;
  final String semanticLabel;
  final bool playing;

  /// Marks the tones of the selected chord within a scale.
  final bool outlined;
}

/// Each tone's note name over its degree. Chips narrow to share one row.
///
/// Only what changed moves: a chip flips when its tone changes, and chips slide
/// in or out only when the number of tones changes.
class ToneChips extends StatefulWidget {
  const ToneChips({
    super.key,
    required this.semanticLabel,
    required this.chips,
    this.scale = 1,
  });

  final String semanticLabel;
  final List<ToneChip> chips;
  final double scale;

  static double height(BuildContext context, double scale) =>
      LargeText.heightOf(
        context,
        text: 29 * 1.2 * scale,
        padding: 13 * scale,
        min: 48 * scale,
      );

  @override
  State<ToneChips> createState() => _ToneChipsState();
}

class _Slot {
  _Slot(this.chip, this.presence);

  ToneChip chip;

  /// How much of its room the chip takes up, from 0 to 1.
  final AnimationController presence;
  bool removing = false;
}

class _ToneChipsState extends State<ToneChips> with TickerProviderStateMixin {
  static const _slideDuration = Duration(milliseconds: 180);

  late List<_Slot> _slots = [
    for (final chip in widget.chips) _slot(chip, presence: 1),
  ];

  _Slot _slot(ToneChip chip, {required double presence}) => _Slot(
    chip,
    AnimationController(vsync: this, duration: _slideDuration, value: presence),
  );

  @override
  void didUpdateWidget(ToneChips oldWidget) {
    super.didUpdateWidget(oldWidget);
    final duration = Motion.of(context).travel(_slideDuration);
    final staying = _slots.where((slot) => !slot.removing).toList();
    final pairs = pairTones(
      [for (final slot in staying) slot.chip.pitchClass],
      [for (final chip in widget.chips) chip.pitchClass],
    );

    final leaving = _slots.toList();
    final next = <_Slot>[];
    for (final (from, to) in pairs) {
      if (from != null) {
        final slot = staying[from];
        while (leaving.first != slot) {
          next.add(leaving.removeAt(0));
        }
        next.add(leaving.removeAt(0));
        if (to != null) {
          slot.chip = widget.chips[to];
        } else {
          _remove(slot, duration);
        }
      } else {
        // A chip still on its way out here turns around.
        final returning = leaving.isNotEmpty && leaving.first.removing;
        final slot = returning
            ? leaving.removeAt(0)
            : _slot(widget.chips[to!], presence: 0);
        slot
          ..chip = widget.chips[to!]
          ..removing = false;
        next.add(slot);
        unawaited(slot.presence.animateTo(1, duration: duration));
      }
    }
    _slots = [...next, ...leaving];
  }

  void _remove(_Slot slot, Duration duration) {
    slot.removing = true;
    unawaited(
      slot.presence.animateBack(0, duration: duration).whenComplete(() {
        if (!mounted || !slot.removing) return;
        setState(() => _slots.remove(slot));
        slot.presence.dispose();
      }),
    );
  }

  @override
  void dispose() {
    for (final slot in _slots) {
      slot.presence.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final scale = widget.scale;
    final gap = 4 * scale;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      child: SizedBox(
        height: ToneChips.height(context, scale),
        child: LayoutBuilder(
          builder: (context, constraints) => AnimatedBuilder(
            animation: Listenable.merge([
              for (final slot in _slots) slot.presence,
            ]),
            builder: (context, _) {
              final shown = [
                for (final slot in _slots)
                  Curves.easeOutCubic.transform(slot.presence.value),
              ];
              final total = math.max(1.0, shown.fold(0.0, (a, b) => a + b));
              final width = math.min(
                54 * scale,
                (constraints.maxWidth + gap) / total - gap,
              );
              final lefts = <double>[];
              var left = 0.0;
              for (final part in shown) {
                lefts.add(left);
                left += (width + gap) * part;
              }
              return Stack(
                children: [
                  for (final (index, slot) in _slots.indexed)
                    Positioned(
                      key: ObjectKey(slot),
                      left: lefts[index],
                      top: 0,
                      bottom: 0,
                      width: width * shown[index],
                      child: ExcludeSemantics(
                        excluding: slot.removing,
                        child: ClipRect(
                          child: OverflowBox(
                            // Held by its moving edge, so the chip travels
                            // instead of being uncovered in place.
                            alignment: Alignment.centerRight,
                            minWidth: width,
                            maxWidth: width,
                            child: _FlippingChip(
                              chip: slot.chip,
                              width: width,
                              scale: scale,
                              scheme: cs,
                            ),
                          ),
                        ),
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

/// Flips over when its tone changes.
class _FlippingChip extends StatelessWidget {
  const _FlippingChip({
    required this.chip,
    required this.width,
    required this.scale,
    required this.scheme,
  });

  final ToneChip chip;
  final double width;
  final double scale;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final tone = ValueKey((chip.note, chip.degree));
    return AnimatedSwitcher(
      duration: Motion.of(context).travel(const Duration(milliseconds: 340)),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => CurrentSizeSwitcherLayout(
        currentChild: current,
        previousChildren: [
          for (final child in previous) ExcludeSemantics(child: child),
        ],
      ),
      transitionBuilder: (child, animation) => ChipFlipTransition(
        animation: animation,
        incoming: child.key == tone,
        child: child,
      ),
      child: _Chip(
        key: tone,
        chip: chip,
        width: width,
        scale: scale,
        scheme: scheme,
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    super.key,
    required this.chip,
    required this.width,
    required this.scale,
    required this.scheme,
  });

  final ToneChip chip;
  final double width;
  final double scale;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.titleMedium!;
    final ink = chip.playing ? scheme.onPrimaryContainer : scheme.onSurface;

    return Semantics(
      container: true,
      label: chip.semanticLabel,
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.all(2),
          // Drawn over the chip, so a heavier ring does not move the text.
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10 * scale),
            border: Border.fromBorderSide(
              chip.playing
                  ? SelectionColors.selectedChipBorder(scheme)
                  : chip.outlined
                  ? BorderSide(color: scheme.primary, width: 1.5)
                  : SelectionColors.restChipBorder(scheme),
            ),
          ),
          decoration: BoxDecoration(
            // Solid, so a flipping chip hides the one behind it.
            color: chip.playing
                ? scheme.primaryContainer
                : scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(10 * scale),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  chip.note,
                  textScaler: LargeText.scalerOf(context),
                  style: base.copyWith(
                    fontSize: 16 * scale,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                    color: ink,
                  ),
                ),
                Text(
                  chip.degree,
                  textScaler: LargeText.scalerOf(context),
                  style: base.copyWith(
                    fontSize: 13 * scale,
                    fontWeight: FontWeight.w400,
                    height: 1.2,
                    color: chip.playing ? ink : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
