import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import '../services/scale_selection.dart';
import 'note_picker.dart';
import 'option_strip.dart';

/// The part of the scale whose options are open on a phone.
enum ScalePart { tonic, scale }

/// The tonic, scale, and 7ths buttons above the chords on phones.
class ScaleSelectorRow extends StatelessWidget {
  const ScaleSelectorRow({
    super.key,
    required this.tonicLabel,
    required this.scaleLabel,
    required this.open,
    required this.onToggle,
    required this.sevenths,
  });

  final String tonicLabel;
  final String scaleLabel;
  final ScalePart? open;
  final ValueChanged<ScalePart> onToggle;
  final Widget sevenths;

  @override
  Widget build(BuildContext context) {
    final tonic = _PickerButton(
      label: tonicLabel,
      semanticLabel: 'Tonic',
      open: open == ScalePart.tonic,
      onTap: () => onToggle(ScalePart.tonic),
    );
    final scale = _PickerButton(
      label: scaleLabel,
      semanticLabel: 'Scale',
      open: open == ScalePart.scale,
      onTap: () => onToggle(ScalePart.scale),
    );
    // Large text gives the scale's name a row of its own.
    if (LargeText.of(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: tonic),
              sevenths,
            ],
          ),
          scale,
        ],
      );
    }
    return Row(
      children: [
        tonic,
        Expanded(child: scale),
        sevenths,
      ],
    );
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({
    required this.label,
    required this.semanticLabel,
    required this.open,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      button: true,
      expanded: open,
      label: semanticLabel,
      value: label,
      onTap: onTap,
      excludeSemantics: true,
      child: _SoftButton(
        color: cs.secondaryContainer,
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _ButtonText(label, color: cs.onSurface),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              open ? Icons.expand_less : Icons.expand_more,
              size: 18,
              color: cs.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// Switches the scale's chords between triads and sevenths.
class SeventhsButton extends StatelessWidget {
  const SeventhsButton({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final bool selected;

  /// Null when the scale has no chords to switch.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final enabled = onChanged != null;
    final onTap = enabled ? () => onChanged!(!selected) : null;
    final ink = selected && enabled ? cs.onPrimary : cs.onSurface;
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      toggled: selected,
      label: 'Seventh chords',
      onTap: onTap,
      excludeSemantics: true,
      child: _SoftButton(
        color: selected && enabled ? cs.primary : cs.secondaryContainer,
        onTap: onTap,
        child: _ButtonText(
          '7ths',
          color: enabled ? ink : ink.withValues(alpha: 0.32),
        ),
      ),
    );
  }
}

class _SoftButton extends StatelessWidget {
  const _SoftButton({
    required this.color,
    required this.onTap,
    required this.child,
  });

  final Color color;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: LargeText.heightOf(context, text: 20),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Center(widthFactor: 1, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _ButtonText extends StatelessWidget {
  const _ButtonText(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      textScaler: LargeText.scalerOf(context),
      style: Theme.of(context).textTheme.labelLarge
          ?.copyWith(fontSize: 16, fontWeight: FontWeight.w600, color: color),
    );
  }
}

class ScaleTonicPicker extends StatelessWidget {
  const ScaleTonicPicker({
    super.key,
    required this.selection,
    required this.noteNameSystem,
    required this.onChanged,
    required this.slide,
  });

  final ScaleSelection selection;
  final NoteNameSystem noteNameSystem;
  final ValueChanged<ScaleSelection Function(ScaleSelection from)> onChanged;
  final SlideCallbacks slide;

  @override
  Widget build(BuildContext context) {
    return NotePicker(
      value: selection.tonic,
      choices: selection.tonicChoices,
      noteNameSystem: noteNameSystem,
      slide: slide,
      onChanged: (pick) =>
          onChanged((from) => from.withTonic(pick(from.tonic))),
    );
  }
}
