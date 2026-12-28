import 'package:flutter/widgets.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A home-screen element a guided-tour step can outline.
enum DemoTarget {
  exploreButton,
  alternatives,
  scaleDegrees,
  lookupButton,
  midiIcon,
}

/// Stable [GlobalKey]s the tour overlay uses to locate the elements each step
/// outlines. Exactly one widget is mounted per key at a time
/// (portrait and landscape layouts build the same element in different places),
/// so a single shared key per role is safe.
class DemoTourKeys {
  DemoTourKeys()
    : exploreButton = GlobalKey(debugLabel: 'demoTour.exploreButton'),
      alternatives = GlobalKey(debugLabel: 'demoTour.alternatives'),
      scaleDegrees = GlobalKey(debugLabel: 'demoTour.scaleDegrees'),
      lookupButton = GlobalKey(debugLabel: 'demoTour.lookupButton'),
      midiIcon = GlobalKey(debugLabel: 'demoTour.midiIcon');

  final GlobalKey exploreButton;
  final GlobalKey alternatives;
  final GlobalKey scaleDegrees;
  final GlobalKey lookupButton;
  final GlobalKey midiIcon;

  GlobalKey forTarget(DemoTarget target) => switch (target) {
    DemoTarget.exploreButton => exploreButton,
    DemoTarget.alternatives => alternatives,
    DemoTarget.scaleDegrees => scaleDegrees,
    DemoTarget.lookupButton => lookupButton,
    DemoTarget.midiIcon => midiIcon,
  };
}

final demoTourKeysProvider = Provider<DemoTourKeys>((ref) => DemoTourKeys());
