import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';

class AppearanceSection extends ConsumerWidget {
  const AppearanceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(appThemeModeProvider);
    final palette = ref.watch(appPaletteProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Appearance', icon: Icons.palette_outlined),

        const SubsectionLabel(title: 'Theme'),
        const SizedBox(height: 8),

        SegmentedButton<ThemeMode>(
          segments: const <ButtonSegment<ThemeMode>>[
            ButtonSegment(
              value: ThemeMode.system,
              label: Text('System'),
              icon: Icon(Icons.settings_outlined),
            ),
            ButtonSegment(
              value: ThemeMode.light,
              label: Text('Light'),
              icon: Icon(Icons.light_mode_outlined),
            ),
            ButtonSegment(
              value: ThemeMode.dark,
              label: Text('Dark'),
              icon: Icon(Icons.dark_mode_outlined),
            ),
          ],
          selected: <ThemeMode>{themeMode},
          onSelectionChanged: (selection) {
            unawaited(
              ref
                  .read(appThemeModeProvider.notifier)
                  .setThemeMode(selection.first),
            );
          },
        ),

        const SizedBox(height: 8),
        ListTile(
          leading: PaletteSwatch(palette: palette),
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
      ],
    );
  }
}

class _PaletteSelectionList extends ConsumerWidget {
  const _PaletteSelectionList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(appPaletteProvider);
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
                  leading: PaletteSwatch(palette: p),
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
