import 'package:flutter/widgets.dart';

/// Fades [child] in and out in place, keeping its space. While hidden it takes
/// no taps and is silent to screen readers.
///
/// [dimmed] fades it partway, for a button that is briefly out of use. That
/// waits a second first, so changing chords does not make it flicker.
class FadeIn extends StatelessWidget {
  const FadeIn({
    super.key,
    required this.visible,
    this.dimmed = false,
    required this.child,
  });

  final bool visible;
  final bool dimmed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: ExcludeFocus(
        excluding: !visible,
        child: ExcludeSemantics(
          excluding: !visible,
          child: AnimatedOpacity(
            opacity: !visible
                ? 0
                : dimmed
                ? 0.38
                : 1,
            duration: Duration(milliseconds: visible && dimmed ? 1600 : 160),
            curve: visible && dimmed
                ? const Interval(0.625, 1, curve: Curves.easeInOut)
                : Curves.linear,
            child: child,
          ),
        ),
      ),
    );
  }
}
