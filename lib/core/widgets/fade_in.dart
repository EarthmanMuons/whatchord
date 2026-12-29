import 'package:flutter/widgets.dart';

/// Fades [child] in and out in place, keeping its space. While hidden it takes
/// no taps and is silent to screen readers.
///
/// [dimmed] fades it partway, for a button that is briefly out of use. That
/// waits a second first, so changing chords does not make it flicker.
///
/// [afterPause] makes it wait a second before easing in, for something that
/// should not draw the eye.
class FadeIn extends StatelessWidget {
  const FadeIn({
    super.key,
    required this.visible,
    this.dimmed = false,
    this.afterPause = false,
    required this.child,
  });

  final bool visible;
  final bool dimmed;
  final bool afterPause;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final (milliseconds, curve) = switch (visible) {
      true when dimmed => (
        1600,
        const Interval(0.625, 1, curve: Curves.easeInOut),
      ),
      true when afterPause => (
        1400,
        const Interval(5 / 7, 1, curve: Curves.easeInOut),
      ),
      _ => (160, Curves.linear),
    };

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
            duration: Duration(milliseconds: milliseconds),
            curve: curve,
            child: child,
          ),
        ),
      ),
    );
  }
}
