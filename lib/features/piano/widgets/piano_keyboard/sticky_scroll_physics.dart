import 'package:material_ui/material_ui.dart';

import '../../services/detent.dart';

/// What [StickyScrollPhysics] sticks to, shared by its copies.
class StickyScrollSpot {
  StickyScrollSpot({
    required this.target,
    required this.canGlide,
    required this.onArrive,
  });

  /// The offset to stick to, or null before layout.
  final double? Function() target;

  /// Whether letting go nearby may move the keys the rest of the way.
  final bool Function() canGlide;

  /// Called when a drag reaches the target.
  final VoidCallback onArrive;

  final Detent _detent = Detent(hold: 10);
  bool _dragging = false;

  /// Whether the drag is resting on the spot. Null until it first moves.
  bool? _resting;

  void startDrag() {
    _detent.reset();
    _resting = null;
    _dragging = true;
  }
}

/// Bouncing scrolling that catches at one spot, and glides to it when a drag ends
/// nearby.
class StickyScrollPhysics extends BouncingScrollPhysics {
  const StickyScrollPhysics({required this.spot, super.parent});

  /// How close a scroll has to end for the keys to glide to the spot.
  static const double _glideDistance = 16;

  final StickyScrollSpot spot;

  @override
  StickyScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      StickyScrollPhysics(spot: spot, parent: buildParent(ancestor));

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final target = spot.target();
    if (target == null || position.outOfRange || !_scrolls(position)) {
      return super.applyPhysicsToUserOffset(position, offset);
    }
    final pixels = position.pixels;
    // Glides end within a fraction of a pixel.
    final near = (pixels - target).abs() < 0.5;
    final resting = near && (spot._resting ?? true);
    final from = resting ? target : pixels;
    // Dragging right scrolls toward the start.
    final move = spot._detent.move(from: from, delta: -offset, target: target);
    spot._resting = move.position == target;
    if (move.arrived) spot.onArrive();
    if (move.position == from - offset) {
      return super.applyPhysicsToUserOffset(position, offset);
    }
    return pixels - move.position;
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final simulation = super.createBallisticSimulation(position, velocity);
    final released = spot._dragging;
    spot._dragging = false;

    final target = spot.target();
    if (!released || target == null || !spot.canGlide()) return simulation;
    final end = simulation?.x(double.infinity) ?? position.pixels;
    if (position.outOfRange ||
        !_scrolls(position) ||
        (end - target).abs() > _glideDistance ||
        (position.pixels - target).abs() < 0.5) {
      return simulation;
    }
    spot.onArrive();
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: toleranceFor(position),
    );
  }

  static bool _scrolls(ScrollMetrics position) =>
      position.maxScrollExtent > position.minScrollExtent;
}
