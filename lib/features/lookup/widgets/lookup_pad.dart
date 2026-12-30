import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import '../providers/lookup_mode_notifier.dart';

/// Manual chord-lookup pad. Replaces the keyboard while lookup mode is active.
///
/// Two rows of buttons: the five accidentals on top and the seven naturals
/// below, offset by half a button so each accidental sits between its
/// neighboring naturals (like a keyboard). Tapping adds a note (repeats
/// allowed); the first note added is the bass. Note names follow the current
/// key.
class LookupPad extends ConsumerWidget {
  const LookupPad({super.key, this.nextPitchClass});

  /// A note to point out as the one to tap next.
  final int? nextPitchClass;

  // (x position in button-widths, pitch class).
  static const List<(double, int)> _naturals = [
    (0, 0),
    (1, 2),
    (2, 4),
    (3, 5),
    (4, 7),
    (5, 9),
    (6, 11),
  ];
  static const List<(double, int)> _accidentals = [
    (0.5, 1),
    (1.5, 3),
    (3.5, 6),
    (4.5, 8),
    (5.5, 10),
  ];

  static const double minTapTarget = 48;

  // Each button carries a 2px inset on every side, so adjacent buttons (rows
  // and columns alike) sit a consistent 4px apart. The cell is the button plus
  // its inset; rows grow with available height between the 48px tap-target
  // floor and a cap so they do not balloon to fill the whole section.
  static const double _minCellHeight = minTapTarget + 4;
  // Cap high enough that rows fill the (limited) available height on phones
  // rather than centering with a gap; the keyboard's 200px ceiling and the
  // bottom safe-area inset are the real limiters.
  static const double _maxCellHeight = 120;

  /// Enough for two rows of [minTapTarget], counting the gaps, which also take
  /// taps, with the padding at its tightest.
  static double minHeight(BuildContext context) =>
      minTapTarget * 2 + _tightPadding(context).vertical;

  static EdgeInsets _fullPadding(BuildContext context) => EdgeInsets.only(
    top: 6,
    bottom: math.max(8, MediaQuery.paddingOf(context).bottom),
  );

  static EdgeInsets _tightPadding(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).bottom;
    // A swipe bar only needs the buttons clear of the bar itself. Taller insets
    // hold Android's navigation buttons.
    final bottom = inset < 40 ? inset.clamp(2.0, 15.0) : inset;
    return EdgeInsets.only(top: 2, bottom: bottom);
  }

  /// Gives up padding before the rows drop below [minTapTarget], so the pad fits
  /// the keyboard's height without moving the page.
  static EdgeInsets _paddingFor(BuildContext context, double height) {
    final full = _fullPadding(context);
    final tight = _tightPadding(context);
    final room = height - minTapTarget * 2 - tight.vertical;
    final given = (room / (full.vertical - tight.vertical)).clamp(0.0, 1.0);
    return EdgeInsets.lerp(tight, full, given)!;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final pcs = ref.watch(lookupModeProvider.select((s) => s.pitchClasses));
    final names = ref.watch(pitchClassNamesProvider);
    final notifier = ref.read(lookupModeProvider.notifier);

    final counts = <int, int>{};
    for (final pc in pcs) {
      counts[pc] = (counts[pc] ?? 0) + 1;
    }
    final bassPc = pcs.isEmpty ? null : pcs.first;

    final noteNameSystem = ref.watch(noteNameSystemProvider);
    String labelFor(int pc) => noteDisplayLabel(
      normalizeNoteNameToAscii(names[pc]),
      noteNameSystem: noteNameSystem,
    );

    // Keep the buttons clear of the screen's safe areas (home indicator and
    // bottom rounded corners, plus side cutouts in landscape where the section
    // is full-bleed). The gray panel still draws edge-to-edge; only the buttons
    // inset. The bottom inset already provides its margin, so don't stack an
    // extra one on top of it.
    final safeArea = MediaQuery.paddingOf(context);
    // Symmetric side inset (largest cutout applied to both sides) to match the
    // app bar and tonality bar.
    final sideInset =
        8 + (safeArea.left > safeArea.right ? safeArea.left : safeArea.right);

    return ColoredBox(
      color: cs.surfaceContainerLow,
      child: LayoutBuilder(
        builder: (context, slot) {
          final padding = _paddingFor(
            context,
            slot.maxHeight,
          ).copyWith(left: sideInset, right: sideInset);
          final constraints = slot.deflate(padding);

          // Rows grow with available height (capped), vertically
          // centered; shrink below the floor only if the slot is too
          // short to fit them.
          final cellHeight = (constraints.maxHeight / 2).clamp(
            _minCellHeight,
            _maxCellHeight,
          );
          final blockHeight = (cellHeight * 2).clamp(
            0.0,
            constraints.maxHeight,
          );
          final rowHeight = blockHeight / 2;
          final buttonWidth = constraints.maxWidth / _naturals.length;
          // Large text stops growing where short rows would crop it.
          final maxTextScale = math.max(
            1.0,
            (rowHeight - 4) / (_NoteButton.fontSize * 1.35),
          );

          Widget rowOf(List<(double, int)> keys) => SizedBox(
            height: rowHeight,
            child: Stack(
              children: [
                for (final (x, pc) in keys)
                  Positioned(
                    left: x * buttonWidth,
                    top: 0,
                    bottom: 0,
                    width: buttonWidth,
                    child: _NoteButton(
                      label: labelFor(pc),
                      count: counts[pc] ?? 0,
                      isBass: pc == bassPc,
                      isNext: pc == nextPitchClass,
                      maxTextScale: maxTextScale,
                      onTap: () => notifier.addNote(pc),
                    ),
                  ),
              ],
            ),
          );

          final naturals = rowOf(_naturals);
          final accidentals = rowOf(_accidentals);

          return Padding(
            padding: padding,
            child: Center(
              child: SizedBox(
                height: blockHeight,
                child: Column(children: [accidentals, naturals]),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NoteButton extends StatelessWidget {
  const _NoteButton({
    required this.label,
    required this.count,
    required this.isBass,
    required this.isNext,
    required this.maxTextScale,
    required this.onTap,
  });

  static const fontSize = 15.0;

  final String label;

  /// How many times this pitch class is in the selection (0 if unselected).
  final int count;
  final bool isBass;
  final bool isNext;
  final double maxTextScale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final selected = count > 0;

    final Color bg;
    final Color fg;
    final BorderSide side;
    if (isBass) {
      bg = cs.primary;
      fg = cs.onPrimary;
      side = BorderSide.none;
    } else if (selected) {
      bg = cs.primaryContainer;
      fg = cs.onPrimaryContainer;
      side = SelectionColors.selectedChipBorder(cs);
    } else {
      bg = cs.surfaceContainerLowest;
      fg = cs.onSurface;
      side = isNext
          ? BorderSide(color: cs.primary, width: 3)
          : SelectionColors.restChipBorder(cs);
    }

    final semanticLabel = isBass
        ? '$label, bass'
        : count > 1
        ? '$label, added $count times'
        : selected
        ? '$label, selected'
        : isNext
        ? '$label, tap next'
        : label;

    // The gaps between buttons take taps too, so each target is a full cell.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onTap,
      child: Semantics(
        button: true,
        selected: selected,
        label: semanticLabel,
        onTap: onTap,
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Material(
            color: bg,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: side,
            ),
            child: InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  Center(
                    child: Text(
                      label,
                      textScaler: MediaQuery.textScalerOf(context)
                          .clamp(maxScaleFactor: maxTextScale),
                      style: TextStyle(
                        color: fg,
                        fontWeight: FontWeight.w600,
                        fontSize: fontSize,
                      ),
                    ),
                  ),
                  if (count > 1)
                    Positioned(
                      top: 3,
                      right: 4,
                      child: Text(
                        '×$count',
                        style: TextStyle(
                          color: fg.withValues(alpha: 0.75),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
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
