import 'package:material_ui/material_ui.dart';
import 'package:whatchord/whatchord.dart';

/// Accessible secondary presentation for a selected upper/lower decomposition.
class PolychordAnnotation extends StatelessWidget {
  const PolychordAnnotation({
    super.key,
    required this.presentation,
    required this.noteNameSystem,
    this.textScaleMultiplier = 1,
  });

  final PolychordPresentation presentation;
  final NoteNameSystem noteNameSystem;
  final double textScaleMultiplier;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final scale = textScaleMultiplier.clamp(1.0, 1.5);
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5);
    final symbolStyle = theme.textTheme.titleMedium!.copyWith(
      color: colors.onSurface,
      fontSize: 18 * scale,
      fontWeight: FontWeight.w600,
      height: 1.18,
    );

    Widget symbol(ChordSymbol symbol) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        chordSymbolTextLabel(symbol, noteNameSystem: noteNameSystem),
        style: symbolStyle,
        textAlign: TextAlign.center,
        textScaler: scaler,
      ),
    );

    return Semantics(
      container: true,
      liveRegion: true,
      label: presentation.semanticLabel,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Polychord',
            textScaler: scaler,
            style: theme.textTheme.bodyLarge!.copyWith(
              color: colors.onSurfaceVariant,
              fontSize: 16 * scale,
            ),
          ),
          const SizedBox(width: 12),
          IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                symbol(presentation.symbol.upper),
                const SizedBox(height: 1),
                ColoredBox(
                  color: colors.onSurface,
                  child: const SizedBox(height: 1.5),
                ),
                const SizedBox(height: 1),
                symbol(presentation.symbol.lower),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
