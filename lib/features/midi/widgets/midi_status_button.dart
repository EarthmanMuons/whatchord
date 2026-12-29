import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/midi_connection.dart';
import '../models/midi_connection_status.dart';
import '../models/midi_device.dart';
import '../providers/midi_connection_status_provider.dart';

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

    return Semantics(
      container: true,
      button: true,
      excludeSemantics: true,
      label: _semanticsLabel(status),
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
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _phaseIcon(status, color: cs.primary, badgeColor: cs.error),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.6),
                  style: Theme.of(context).textTheme.labelLarge!
                      .copyWith(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
    dimension: 20,
    child: CircularProgressIndicator.adaptive(
      strokeWidth: 2,
      valueColor: AlwaysStoppedAnimation<Color>(color),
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

String _semanticsLabel(MidiConnectionStatus status) {
  final name = status.deviceName;
  if (status.phase == MidiConnectionPhase.connected &&
      name != null &&
      name.isNotEmpty) {
    return 'MIDI connected to $name';
  }
  return 'MIDI ${status.title}';
}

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
