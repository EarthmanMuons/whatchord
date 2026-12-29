/// A sticky spot in a drag. A movement that reaches the target stops there, and
/// has to pull [hold] further to leave.
///
/// The part of a pull spent leaving is dropped, so nothing jumps.
class Detent {
  Detent({required this.hold});

  final double hold;

  double _pull = 0;

  /// Forgets a pull that never got away. Call it when a drag starts.
  void reset() => _pull = 0;

  /// Where moving [from] by [delta] ends up, and whether it has just reached
  /// [target].
  ({double position, bool arrived}) move({
    required double from,
    required double delta,
    required double target,
  }) {
    final next = from + delta;
    if (from == target) {
      _pull += delta;
      if (_pull.abs() <= hold) return (position: target, arrived: false);
      final left = target + _pull - hold * _pull.sign;
      _pull = 0;
      return (position: left, arrived: false);
    }

    final reached = from < target ? next >= target : next <= target;
    final past = next - target;
    // A movement fast enough to clear the spot goes straight through.
    if (!reached || past.abs() > hold) return (position: next, arrived: false);
    _pull = past;
    return (position: target, arrived: true);
  }
}
