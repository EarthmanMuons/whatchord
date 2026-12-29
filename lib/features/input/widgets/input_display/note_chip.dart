import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';

/// How a sounding note is being held, shown by the weight of its outline.
enum NoteChipState {
  /// Pressed, with the pedal up.
  plain,

  /// Pressed, with the pedal down.
  engaged,

  /// Held only by the pedal.
  sustained,
}

/// A sounding note's name. The chip flips when the name changes and animates
/// its width to fit.
class NoteChip extends StatelessWidget {
  const NoteChip({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.semanticValue,
    required this.state,
    required this.sizeScale,
    required this.verticalScale,
  });

  static const Duration _resizeDuration = Duration(milliseconds: 90);
  static const double _horizontalPadding = 10;

  final String label;
  final String semanticLabel;
  final String semanticValue;
  final NoteChipState state;
  final double sizeScale;
  final double verticalScale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final labelStyle = theme.textTheme.titleMedium?.copyWith(
      color: cs.onSurface,
    );
    final fontSize = labelStyle?.fontSize ?? 16.0;
    final defaultHeight = labelStyle?.height ?? 1.2;
    final extraVertical = ((defaultHeight - 1.0) * fontSize / 2).clamp(
      0.0,
      8.0,
    );
    final labelStrut = StrutStyle(
      fontSize: fontSize,
      height: 1.0,
      forceStrutHeight: true,
    );
    final border = switch (state) {
      NoteChipState.plain => SelectionColors.restChipBorder(cs),
      NoteChipState.engaged => BorderSide(
        color: cs.outlineVariant.withValues(alpha: 0.78),
        width: 1.0,
      ),
      NoteChipState.sustained => BorderSide(
        color: cs.outlineVariant.withValues(alpha: 0.92),
        width: 1.6,
      ),
    };

    // A BoxDecoration border adds its width to the chip's layout size, so trim
    // the padding by any extra width to keep a plain chip's footprint.
    const baseBorderWidth = 1.0;
    final borderInset = border.width - baseBorderWidth;

    final motion = Motion.of(context);

    return Semantics(
      container: true,
      label: semanticLabel,
      value: semanticValue,
      child: ExcludeSemantics(
        child: AnimatedSize(
          duration: motion.travel(_resizeDuration),
          curve: Curves.easeOutCubic,
          alignment: Alignment.centerLeft,
          child: AnimatedSwitcher(
            duration: motion.travel(const Duration(milliseconds: 340)),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            layoutBuilder: (currentChild, previousChildren) {
              return CurrentSizeSwitcherLayout(
                currentChild: currentChild,
                previousChildren: previousChildren,
              );
            },
            transitionBuilder: (child, animation) {
              return ChipFlipTransition(
                animation: animation,
                incoming: child.key == ValueKey(label),
                child: child,
              );
            },
            child: AnimatedContainer(
              key: ValueKey(label),
              duration: const Duration(milliseconds: 120),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10 * sizeScale),
                border: Border.fromBorderSide(border),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: _horizontalPadding * sizeScale - borderInset,
                vertical: (6 * verticalScale) + extraVertical - borderInset,
              ),
              child: Text(
                label,
                strutStyle: labelStrut,
                style: labelStyle,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
