import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';

import '../models/midi_connection.dart';
import '../models/midi_connection_status.dart';
import '../models/midi_device.dart';
import '../providers/midi_connection_status_provider.dart';

const _changeDuration = Duration(milliseconds: 300);

/// The connection as an icon and a name: the instrument's when connected, or
/// what needs doing.
class MidiStatusButton extends ConsumerWidget {
  const MidiStatusButton({
    super.key,
    required this.onPressed,
    this.onLongPress,
  });

  final VoidCallback onPressed;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final status = ref.watch(midiConnectionStatusProvider);
    final label = switch (status.phase) {
      MidiConnectionPhase.connected => status.deviceName ?? status.title,
      MidiConnectionPhase.idle => 'Connect MIDI',
      _ => status.title,
    };

    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6),
      style: Theme.of(context).textTheme.labelLarge!
          .copyWith(fontSize: 15, fontWeight: FontWeight.w600),
    );

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _CrossFade(
          // Reconnecting keeps the spinner that connecting started.
          id: _isBusy(status.phase)
              ? null
              : (status.phase, status.deviceTransport),
          child: _phaseIcon(status, color: cs.primary, badgeColor: cs.error),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: _CrossFade(
            id: label,
            // Shrinks what needs doing to fit, but cuts off a long name.
            child: status.phase == MidiConnectionPhase.connected
                ? text
                : FittedBox(fit: BoxFit.scaleDown, child: text),
          ),
        ),
      ],
    );

    return Semantics(
      container: true,
      button: true,
      excludeSemantics: true,
      label: _semanticsLabel(status, label),
      onTap: onPressed,
      onTapHint: 'Open MIDI settings',
      child: Tooltip(
        message: _tooltipFromStatus(status),
        child: TextButton(
          onPressed: onPressed,
          onLongPress: onLongPress,
          style: TextButton.styleFrom(
            foregroundColor: cs.onSurface,
            iconColor: cs.primary,
            // A quiet fill marks it as a button.
            backgroundColor: cs.surfaceContainerHigh,
            shape: const StadiumBorder(),
            // Slimmer than the 48 high area that takes taps.
            minimumSize: const Size(48, 36),
            tapTargetSize: MaterialTapTargetSize.padded,
            visualDensity: VisualDensity.standard,
            padding: const EdgeInsets.fromLTRB(12, 4, 16, 4),
            iconSize: 18,
          ),
          // Keeps a longer name inside while the button shrinks.
          child: ClipRect(
            child: MotionSize(
              duration: _changeDuration,
              curve: Curves.easeInOutCubic,
              alignment: Alignment.centerLeft,
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

bool _isBusy(MidiConnectionPhase phase) =>
    phase == MidiConnectionPhase.connecting ||
    phase == MidiConnectionPhase.retrying;

/// Fades one child out and then the next one in, taking the next one's size.
class _CrossFade extends StatelessWidget {
  const _CrossFade({required this.id, required this.child});

  final Object? id;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => AnimatedSwitcher(
      duration: _changeDuration,
      switchInCurve: const Interval(0.4, 1),
      switchOutCurve: const Interval(0.6, 1),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerLeft,
        clipBehavior: Clip.none,
        children: [
          for (final child in previous)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                child: Center(widthFactor: 1, child: child),
              ),
            ),
          ?current,
        ],
      ),
      child: KeyedSubtree(key: ValueKey(id), child: child),
    ),
  );
}

Widget _phaseIcon(
  MidiConnectionStatus status, {
  required Color color,
  required Color badgeColor,
}) => switch (status.phase) {
  MidiConnectionPhase.connected => Icon(switch (status.deviceTransport) {
    MidiTransportType.usb => Icons.usb,
    MidiTransportType.network => Icons.wifi,
    MidiTransportType.ble ||
    MidiTransportType.unknown ||
    null => Icons.bluetooth,
  }),
  MidiConnectionPhase.connecting ||
  MidiConnectionPhase.retrying => SizedBox.square(
    // The size of the icons, so the name beside it stays put.
    dimension: 18,
    child: FittedBox(
      child: Padding(
        // Room for the stroke, which straddles the edge.
        padding: const EdgeInsets.all(1),
        child: SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator.adaptive(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ),
    ),
  ),
  MidiConnectionPhase.bluetoothUnavailable ||
  MidiConnectionPhase.deviceUnavailable ||
  MidiConnectionPhase.error => _badgeIcon(
    base: const Icon(Icons.bluetooth_disabled),
    badgeColor: badgeColor,
  ),
  MidiConnectionPhase.idle => const Icon(Icons.bluetooth_disabled),
};

/// Starts with the [visible] words, which are what Voice Control listens for.
String _semanticsLabel(MidiConnectionStatus status, String visible) =>
    switch (status.phase) {
      MidiConnectionPhase.idle => visible,
      MidiConnectionPhase.connected => '$visible, MIDI connected',
      _ => '$visible, MIDI',
    };

String _tooltipFromStatus(MidiConnectionStatus status) {
  final name = status.deviceName;
  if (status.phase == MidiConnectionPhase.connected &&
      name != null &&
      name.isNotEmpty) {
    return 'MIDI: Connected to $name';
  }

  return 'MIDI: ${status.title}';
}

Widget _badgeIcon({required Widget base, required Color badgeColor}) {
  return Stack(
    clipBehavior: Clip.none,
    children: [
      base,
      Positioned(
        right: -1,
        bottom: -1,
        child: DecoratedBox(
          decoration: BoxDecoration(color: badgeColor, shape: BoxShape.circle),
          child: const Padding(
            padding: EdgeInsets.all(2),
            child: Icon(Icons.priority_high, size: 10, color: Colors.white),
          ),
        ),
      ),
    ],
  );
}
