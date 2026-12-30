import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/lookup/lookup.dart';
import 'package:whatchord_app/features/midi/midi.dart';
import 'package:whatchord_app/features/onboarding/onboarding.dart';

/// How long full screen's bar stays after it is called up.
const fullScreenBarDuration = Duration(seconds: 3);

typedef FullScreenState = ({bool active, bool barCalled});

/// The main page with only the chord and the piano, for reading from a
/// distance. Not saved, so the app always opens with its controls in place.
final fullScreenProvider =
    NotifierProvider<FullScreenNotifier, FullScreenState>(
      FullScreenNotifier.new,
    );

final fullScreenActiveProvider = Provider<bool>(
  (ref) => ref.watch(fullScreenProvider.select((s) => s.active)),
);

/// Keeps the screen lit longer in full screen, where a teacher may be talking
/// between chords.
Duration fullScreenIdleAfter(Ref ref) => ref.watch(fullScreenActiveProvider)
    ? const Duration(minutes: 10)
    : defaultIdleAfter;

/// Whether the main page can switch to full screen: entering notes and the
/// first-chord guide both need the controls it hides.
final fullScreenAvailableProvider = Provider<bool>(
  (ref) =>
      !ref.watch(lookupActiveProvider) &&
      !ref.watch(firstChordGuideActiveProvider),
);

/// The bar also stays while no instrument is connected, so an empty page never
/// looks like the app has stopped.
final fullScreenBarVisibleProvider = Provider<bool>((ref) {
  final (:active, :barCalled) = ref.watch(fullScreenProvider);
  return active && (barCalled || !ref.watch(_connectedProvider));
});

final _connectedProvider = Provider<bool>(
  (ref) => ref.watch(
    midiConnectionStatusProvider.select(
      (status) => status.phase == MidiConnectionPhase.connected,
    ),
  ),
);

class FullScreenNotifier extends Notifier<FullScreenState> {
  static const FullScreenState _off = (active: false, barCalled: false);

  Timer? _timer;

  /// Whether keyboard focus is in the bar.
  bool _barHeld = false;

  @override
  FullScreenState build() {
    ref.onDispose(() => _timer?.cancel());
    // A shared link can open note entry from anywhere.
    ref.listen(fullScreenAvailableProvider, (_, available) {
      if (!available) exit();
    });
    // Shows what connected before the bar goes.
    ref.listen(_connectedProvider, (_, connected) {
      if (connected && state.active) _callBar();
    });
    return _off;
  }

  void enter() {
    if (state.active || !ref.read(fullScreenAvailableProvider)) return;
    state = (active: true, barCalled: false);
  }

  void exit() {
    _timer?.cancel();
    _barHeld = false;
    state = _off;
  }

  void toggleBar() {
    if (!state.active) return;
    if (!state.barCalled) return _callBar();

    _timer?.cancel();
    _barHeld = false;
    state = (active: true, barCalled: false);
  }

  /// Brings the bar up, or keeps it up longer.
  void showBar() {
    if (state.active) _callBar();
  }

  /// Keeps the bar up while someone moves through it with a keyboard.
  void holdBar(bool held) {
    if (!state.active || held == _barHeld) return;
    _barHeld = held;
    if (held || state.barCalled) _callBar();
  }

  void _callBar() {
    _timer?.cancel();
    state = (active: true, barCalled: true);
    if (_barHeld) return;
    _timer = Timer(
      fullScreenBarDuration,
      () => state = (active: true, barCalled: false),
    );
  }
}
