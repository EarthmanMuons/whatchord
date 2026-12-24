import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/theory/theory.dart';

class ChordDisplaySection extends ConsumerWidget {
  const ChordDisplaySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chordNotationStyle = ref.watch(chordNotationStyleProvider);
    final noteNameSystem = ref.watch(noteNameSystemProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
          title: 'Chord Display Options',
          icon: Icons.queue_music_outlined,
        ),

        const SubsectionLabel(title: 'Notation Style'),
        RadioGroup<ChordNotationStyle>(
          groupValue: chordNotationStyle,
          onChanged: (ChordNotationStyle? style) {
            if (style == null) return;
            unawaited(
              ref.read(chordNotationStyleProvider.notifier).setStyle(style),
            );
          },
          child: const Column(
            children: [
              _SettingsRadioOption<ChordNotationStyle>(
                title: Text('Textual'),
                subtitle: Text('Cmaj7, F♯m7(♭5), Bdim7'),
                value: ChordNotationStyle.textual,
              ),
              _SettingsRadioOption<ChordNotationStyle>(
                title: Text('Symbolic'),
                subtitle: Text('CΔ7, F♯ø7, B°7'),
                value: ChordNotationStyle.symbolic,
              ),
            ],
          ),
        ),

        const SubsectionLabel(title: 'Note Names'),
        RadioGroup<NoteNameSystem>(
          groupValue: noteNameSystem,
          onChanged: (NoteNameSystem? system) {
            if (system == null) return;
            unawaited(
              ref.read(noteNameSystemProvider.notifier).setSystem(system),
            );
          },
          child: const Column(
            children: [
              _SettingsRadioOption<NoteNameSystem>(
                title: Text('International'),
                subtitle: Text('C, F♯, B♭'),
                value: NoteNameSystem.international,
              ),
              _SettingsRadioOption<NoteNameSystem>(
                title: Text('German'),
                subtitle: Text('C, Fis, B'),
                value: NoteNameSystem.german,
              ),
              _SettingsRadioOption<NoteNameSystem>(
                title: Text('Fixed-Do'),
                subtitle: Text('Do, Fa♯, Si♭'),
                value: NoteNameSystem.fixedDo,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingsRadioOption<T> extends StatelessWidget {
  const _SettingsRadioOption({
    required this.title,
    required this.subtitle,
    required this.value,
  });

  final Widget title;
  final Widget subtitle;
  final T value;

  @override
  Widget build(BuildContext context) {
    return RadioListTile<T>(
      contentPadding: EdgeInsets.zero,
      visualDensity: const VisualDensity(vertical: -2),
      title: title,
      subtitle: subtitle,
      value: value,
    );
  }
}
