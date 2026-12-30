import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/theory/theory.dart';

/// The chord on each degree of a scale. Tapping one highlights its notes, and
/// its arrow opens it as a chord.
class ScaleChordList extends StatelessWidget {
  const ScaleChordList({
    super.key,
    required this.harmony,
    required this.tonality,
    required this.notation,
    required this.noteNameSystem,
    required this.showSevenths,
    required this.selectedOrdinal,
    required this.onSelect,
    required this.onOpen,
  });

  /// Null for scales without a standard chord on each degree.
  final ScaleHarmony? harmony;
  final Tonality tonality;
  final ChordNotationStyle notation;
  final NoteNameSystem noteNameSystem;
  final bool showSevenths;
  final int? selectedOrdinal;
  final ValueChanged<ScaleDegreeHarmony> onSelect;
  final ValueChanged<ScaleDegreeHarmony> onOpen;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final harmony = this.harmony;
    if (harmony == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'This scale has no standard chord on each degree.',
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: cs.onSurfaceVariant),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) => _rows(
        context,
        harmony,
        notesBelow:
            LargeText.of(context) ||
            _widestNotes(context, harmony) >
                constraints.maxWidth - _ChordRow.widthBesideNotes(context),
      ),
    );
  }

  double _widestNotes(BuildContext context, ScaleHarmony harmony) {
    var widest = 0.0;
    for (final degree in harmony.degrees) {
      final painter = TextPainter(
        text: TextSpan(
          text: _notes(harmony, degree, noteDisplayLabel).join(' '),
          style: _ChordRow.notesStyle(context),
        ),
        textDirection: Directionality.of(context),
        textScaler: LargeText.scalerOf(context),
      )..layout();
      widest = math.max(widest, painter.width);
      painter.dispose();
    }
    return widest;
  }

  Widget _rows(
    BuildContext context,
    ScaleHarmony harmony, {
    required bool notesBelow,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _ColumnHeaders(notesBelow: notesBelow),
        for (final degree in harmony.degrees) ...[
          Container(height: 1, color: cs.outlineVariant),
          _ChordRow(
            roman: showSevenths ? degree.seventhRoman : degree.triadRoman,
            symbol: scaleDegreeChordSymbolParts(
              degree: degree,
              showSevenths: showSevenths,
              tonality: tonality,
              notation: notation,
              noteNameSystem: noteNameSystem,
            ),
            spokenDegree: spokenDegreeLabel(degree.degreeLabel),
            spokenChord: scaleDegreeChordSpokenName(
              degree: degree,
              showSevenths: showSevenths,
              tonality: tonality,
              noteNameSystem: noteNameSystem,
            ),
            notes: _notes(harmony, degree, noteDisplayLabel).join(' '),
            spokenNotes: _notes(harmony, degree, _spokenNote).join(', '),
            notesBelow: notesBelow,
            selected: degree.ordinal == selectedOrdinal,
            onSelect: () => onSelect(degree),
            onOpen: () => onOpen(degree),
          ),
        ],
      ],
    );
  }

  List<String> _notes(
    ScaleHarmony harmony,
    ScaleDegreeHarmony degree,
    String Function(String name, {NoteNameSystem noteNameSystem}) label,
  ) => [
    for (final name in harmony.chordToneNames(degree, seventh: showSevenths))
      label(name, noteNameSystem: noteNameSystem),
  ];

  static String _spokenNote(
    String name, {
    NoteNameSystem noteNameSystem = NoteNameSystem.international,
  }) => noteSemanticLabel(
    name,
    noteNameSystem: noteNameSystem,
    includeNatural: false,
  );
}

class _ColumnHeaders extends StatelessWidget {
  const _ColumnHeaders({required this.notesBelow});

  final bool notesBelow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget label(String text) => Text(
      text,
      maxLines: 1,
      textScaler: LargeText.scalerOf(context),
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );

    // The rows name themselves to screen readers.
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            const SizedBox(width: 8),
            SizedBox(
              width: _ChordRow._degreeWidthOf(context),
              child: label('Degree'),
            ),
            Expanded(child: label('Chord')),
            if (!notesBelow) label('Notes'),
            const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }
}

class _ChordRow extends StatelessWidget {
  const _ChordRow({
    required this.roman,
    required this.symbol,
    required this.spokenDegree,
    required this.spokenChord,
    required this.notes,
    required this.spokenNotes,
    required this.notesBelow,
    required this.selected,
    required this.onSelect,
    required this.onOpen,
  });

  final String roman;
  final ChordSymbolDisplayParts symbol;
  final String spokenDegree;
  final String spokenChord;
  final String notes;
  final String spokenNotes;

  /// Puts the notes under the chord, for large text and narrow columns.
  final bool notesBelow;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onOpen;

  static const _symbolSize = 28.0;

  /// Room for most chords at full size beside their notes.
  static const _chordWidth = 88.0;

  /// What a row needs besides its notes when they share the chord's line.
  static double widthBesideNotes(BuildContext context) =>
      8 + _degreeWidthOf(context) + _chordWidth + 8 + 48;

  static TextStyle? notesStyle(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium?.copyWith(
        fontSize: 14,
        letterSpacing: 0.4,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );

  /// Rows with notes below grow to fit, since long note lists wrap.
  static Widget _rowHeight({required bool grows, required Widget child}) =>
      grows
      ? IntrinsicHeight(child: child)
      : SizedBox(height: 48, child: child);

  static double _degreeWidthOf(BuildContext context) =>
      LargeText.of(context) ? 108 : 80;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final scaler = LargeText.scalerOf(context);
    final textTheme = Theme.of(context).textTheme;
    final large = LargeText.of(context);
    final symbolSize = large ? _symbolSize * 1.4 : _symbolSize;
    final chord = SizedBox(
      height: symbolSize * 1.1,
      child: ChordSymbolText(
        parts: symbol,
        maxSize: symbolSize,
        alignment: Alignment.centerLeft,
        colors: ChordColors.of(context).copyWith(root: cs.onSurface),
      ),
    );
    final noteNames = Text(
      notes,
      maxLines: notesBelow ? null : 1,
      textScaler: scaler,
      style: notesStyle(context),
    );

    return Material(
      color: selected ? SelectionColors.selectedRow(cs) : Colors.transparent,
      child: _rowHeight(
        grows: notesBelow,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Semantics(
                container: true,
                button: true,
                selected: selected,
                label: 'Scale degree $spokenDegree, $spokenChord',
                value: spokenNotes,
                onTap: onSelect,
                onTapHint: 'Highlight its notes',
                excludeSemantics: true,
                child: InkWell(
                  onTap: onSelect,
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      SizedBox(
                        width: _degreeWidthOf(context) - 4,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text.rich(
                            TextSpan(children: scaleDegreeRomanSpans(roman)),
                            maxLines: 1,
                            textScaler: scaler,
                            style: textTheme.titleMedium?.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: cs.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      if (notesBelow)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [chord, noteNames],
                            ),
                          ),
                        )
                      else ...[
                        Expanded(child: chord),
                        const SizedBox(width: 8),
                        noteNames,
                      ],
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: onOpen,
              tooltip: 'Explore $spokenChord',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
