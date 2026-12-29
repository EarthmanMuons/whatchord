import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/theory/theory.dart';

/// The looks side by side, each a small sample of the main page.
class LookPicker extends StatelessWidget {
  const LookPicker({
    super.key,
    required this.look,
    required this.palette,
    required this.onChanged,
  });

  final AppLook look;
  final AppPalette palette;
  final ValueChanged<AppLook> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final option in AppLook.values) ...[
          if (option != AppLook.values.first) const SizedBox(width: 8),
          Expanded(
            child: _LookOption(
              look: option,
              palette: palette,
              selected: option == look,
              onTap: () => onChanged(option),
            ),
          ),
        ],
      ],
    );
  }
}

class _LookOption extends StatelessWidget {
  const _LookOption({
    required this.look,
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final AppLook look;
  final AppPalette palette;
  final bool selected;
  final VoidCallback onTap;

  static const _radius = BorderRadius.all(Radius.circular(12));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: '${look.label} theme',
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: _radius,
        onTap: onTap,
        child: Column(
          children: [
            Container(
              height: 64,
              foregroundDecoration: BoxDecoration(
                borderRadius: _radius,
                border: Border.all(
                  color: selected ? cs.primary : cs.outlineVariant,
                  width: selected ? 2.5 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: _radius,
                child: look == AppLook.system
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final half in [AppLook.light, AppLook.dark])
                            Expanded(
                              child: _Sample(
                                look: half,
                                palette: palette,
                                rootOnly: true,
                              ),
                            ),
                        ],
                      )
                    : _Sample(look: look, palette: palette),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 6, 2, 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  look.label,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: cs.onSurface,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sample extends StatelessWidget {
  const _Sample({
    required this.look,
    required this.palette,
    this.rootOnly = false,
  });

  final AppLook look;
  final AppPalette palette;

  /// Shows a single letter, for a sample half as wide.
  final bool rootOnly;

  @override
  Widget build(BuildContext context) {
    final theme = buildAppTheme(palette: palette, look: look);

    return ColoredBox(
      color: theme.colorScheme.surface,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: rootOnly ? 4 : 12,
          vertical: 12,
        ),
        child: ChordSymbolText(
          parts: ChordSymbolDisplayParts(
            root: 'C',
            quality: rootOnly ? '' : 'm7',
            bass: null,
          ),
          maxSize: 34,
          alignment: Alignment.center,
          colors: theme.extension<ChordColors>(),
        ),
      ),
    );
  }
}
