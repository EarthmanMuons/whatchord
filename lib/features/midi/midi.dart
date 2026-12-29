/// MIDI device connection infrastructure (Bluetooth + wired/native).
///
/// ## Architecture Layers
///
/// 1. **Transport** ([MidiDeviceManager]):
///    - Bluetooth central management, scanning, and device discovery.
///    - Low-level connect/disconnect operations.
///
/// 2. **Connection Workflow** ([MidiConnectionNotifier]):
///    - Retry logic, auto-reconnect, backoff.
///    - User-facing connection state machine.
///
/// 3. **Presentation** ([MidiConnectionStatus]):
///    - UI-friendly status labels and details.
///    - Computed from connection state.
///
/// 4. **Input** ([MidiInputNotifier]):
///    - Sole reader of the plugin's parsed message stream.
///    - Held notes, sustain pedal, and normalized events from one reducer.
///
/// ## Usage
///
/// Most app code should interact with:
/// - [midiConnectionStateProvider] for connection state.
/// - [midiSoundingNoteNumbersProvider] for sounding note numbers.
/// - [MidiSettingsPage] for user-facing controls.
library;

export 'models/midi_connection.dart';
export 'models/midi_connection_status.dart';
export 'models/midi_exception.dart';

export 'providers/app_midi_lifecycle_provider.dart';
export 'providers/midi_connection_notifier.dart';
export 'providers/midi_connection_status_provider.dart';
export 'providers/midi_input_notifier.dart';
export 'providers/midi_note_state_provider.dart';
export 'providers/midi_output_sender_provider.dart';
export 'providers/midi_preferences_notifier.dart';

export 'pages/midi_settings_page.dart';

export 'services/midi_output_sender.dart';

export 'widgets/midi_status_button.dart';
export 'widgets/wakelock_controller.dart';
