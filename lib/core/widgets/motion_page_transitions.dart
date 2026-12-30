import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// The platform's own page transitions, or a plain fade when motion is reduced.
final motionPageTransitions = PageTransitionsTheme(
  builders: {
    for (final MapEntry(:key, :value)
        in const PageTransitionsTheme().builders.entries)
      key: _MotionPageTransitionsBuilder(value),
  },
);

class _MotionPageTransitionsBuilder extends PageTransitionsBuilder {
  const _MotionPageTransitionsBuilder(this.platform);

  final PageTransitionsBuilder platform;

  @override
  Duration get transitionDuration => platform.transitionDuration;

  @override
  Duration get reverseTransitionDuration => platform.reverseTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      (context, animation, secondaryAnimation, allowSnapshotting, child) =>
          Motion.of(context).reduced
          ? child
          : platform.delegatedTransition?.call(
              context,
              animation,
              secondaryAnimation,
              allowSnapshotting,
              child,
            );

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (!Motion.of(context).reduced) {
      return platform.buildTransitions(
        route,
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    // The platform's transition stays, held at its end, for its back gesture.
    return FadeTransition(
      opacity: animation,
      child: platform.buildTransitions(
        route,
        context,
        kAlwaysCompleteAnimation,
        kAlwaysDismissedAnimation,
        child,
      ),
    );
  }
}
