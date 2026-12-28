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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const _ColumnHeaders(),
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
            notes: _notes(harmony, degree),
            selected: degree.ordinal == selectedOrdinal,
            onSelect: () => onSelect(degree),
            onOpen: () => onOpen(degree),
          ),
        ],
      ],
    );
  }

  String _notes(ScaleHarmony harmony, ScaleDegreeHarmony degree) {
    final names = harmony.toneNames;
    return [
      for (final step in [0, 2, 4, if (showSevenths) 6])
        noteDisplayLabel(
          names[(degree.ordinal - 1 + step) % names.length],
          noteNameSystem: noteNameSystem,
        ),
    ].join(' ');
  }
}

class _ColumnHeaders extends StatelessWidget {
  const _ColumnHeaders();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget label(String text) => Text(
      text,
      maxLines: 1,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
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
            SizedBox(width: _ChordRow._degreeWidth, child: label('Degree')),
            Expanded(child: label('Chord')),
            label('Notes'),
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
    required this.notes,
    required this.selected,
    required this.onSelect,
    required this.onOpen,
  });

  final String roman;
  final ChordSymbolDisplayParts symbol;
  final String notes;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onOpen;

  static const _symbolSize = 28.0;
  static const _degreeWidth = 80.0;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4);
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: selected ? SelectionColors.selectedRow(cs) : Colors.transparent,
      child: SizedBox(
        height: 48,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Semantics(
                container: true,
                button: true,
                selected: selected,
                label: 'Scale degree $roman, $symbol',
                value: notes,
                onTap: onSelect,
                onTapHint: 'Highlight its notes',
                excludeSemantics: true,
                child: InkWell(
                  onTap: onSelect,
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      SizedBox(
                        width: _degreeWidth - 4,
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
                      Expanded(
                        child: SizedBox(
                          height: _symbolSize * 1.1,
                          child: ChordSymbolText(
                            parts: symbol,
                            maxSize: _symbolSize,
                            alignment: Alignment.centerLeft,
                            colors: ChordColors.of(context)
                                .copyWith(root: cs.onSurface),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        notes,
                        maxLines: 1,
                        textScaler: scaler,
                        style: textTheme.bodyMedium?.copyWith(
                          fontSize: 14,
                          letterSpacing: 0.4,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: onOpen,
              tooltip: 'Explore $symbol',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
