import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';

import 'look_picker.dart';

class AppearanceSection extends ConsumerWidget {
  const AppearanceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(appLookProvider);
    final palette = ref.watch(appPaletteProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Appearance', icon: Icons.palette_outlined),

        const SubsectionLabel(title: 'Theme'),
        const SizedBox(height: 8),

        LookPicker(
          look: look,
          palette: palette,
          onChanged: (look) =>
              unawaited(ref.read(appLookProvider.notifier).setLook(look)),
        ),

        const SizedBox(height: 8),
        Semantics(
          container: true,
          child: ListTile(
            leading: PaletteSwatch(palette: palette, look: look),
            title: const Text('Color Palette'),
            subtitle: Text(palette.label),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await showAdaptiveSelectionSheet<void>(
                context: context,
                title: 'Color Palette',
                builder: (context) {
                  return const _PaletteSelectionList();
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PaletteSelectionList extends ConsumerWidget {
  const _PaletteSelectionList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(appPaletteProvider);
    final look = ref.watch(appLookProvider);
    final cs = Theme.of(context).colorScheme;
    final selectedRowColor = cs.primaryContainer.withValues(alpha: 0.55);

    return ListView(
      shrinkWrap: true,
      children: [
        for (final p in AppPalette.values)
          Semantics(
            container: true,
            button: true,
            selected: p == current,
            label: '${p.label} palette',
            onTap: () => ref.read(appPaletteProvider.notifier).setPalette(p),
            onTapHint: 'Apply color palette',
            child: ExcludeSemantics(
              child: Material(
                type: MaterialType.transparency,
                child: ListTile(
                  selected: p == current,
                  selectedColor: cs.onSurface,
                  selectedTileColor: selectedRowColor,
                  textColor: cs.onSurface,
                  iconColor: cs.onSurfaceVariant,
                  leading: PaletteSwatch(palette: p, look: look),
                  title: Text(p.label),
                  trailing: p == current
                      ? Icon(Icons.check, color: cs.primary)
                      : null,
                  onTap: () =>
                      ref.read(appPaletteProvider.notifier).setPalette(p),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
