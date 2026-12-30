# MIDI Architecture

This document explains how the MIDI feature is structured and why key defensive
behaviors exist.

## Goals

- Keep MIDI transport logic isolated from UI.
- Keep reconnect behavior deterministic and cancelable.
- Ensure lifecycle transitions (foreground/background) do not leave stale
  connected state.
- Prefer explicit state transitions over implicit side effects.

## Provider Responsibilities

### `midiConnectionStateProvider` (`MidiConnectionNotifier`)

High-level connection orchestration and UI-facing connection state machine.

- Owns `MidiConnectionState` phases (`idle`, `connecting`, `retrying`,
  `connected`, `bluetoothUnavailable`, `deviceUnavailable`, `error`).
- Runs auto-reconnect flows and backoff.
- Handles cancel semantics and reconnect single-flight guard.
- Publishes state changes for UI.
- Persists last-connected device on confirmed connect.

It does not directly talk to the plugin.

### `midiDeviceManagerProvider` (`MidiDeviceManager`)

Transport and device graph manager.

- Starts and primes Bluetooth central lazily for wireless scan/reconnect flows.
- Starts/stops scanning and refreshes device snapshots.
- Performs connect/disconnect/reconnect operations.
- Reconciles stale connection snapshots against plugin truth.
- Watches setup and Bluetooth state streams and keeps device transport state
  updated.
- Runs connected-device watchdog in foreground.

It does not own user-facing reconnect policy.

### `midiBleServiceProvider` (`MidiBleService`)

Thin plugin boundary around `flutter_midi_command`.

- Maps plugin types to app models.
- Adds hard timeouts around plugin calls that can hang.
- Exposes streams and low-level connect/disconnect/device APIs.

No policy decisions live here.

### `midiInputProvider` (`MidiInputNotifier`)

The only reader of the raw message stream. It feeds one `MidiInputReducer`
(`domain/`, plain Dart) and publishes both of its outputs:

- the held notes and pedal, as `MidiNoteState`
- the normalized `InputTemporalEvent` stream

`midiNoteStateProvider`, `midiTemporalEventsProvider`, and
`midiNoteEventsProvider` are thin views of these. Nothing else may interpret raw
MIDI, because two interpretations of the same messages eventually disagree.

The reducer's rules:

- Only the connected device is admitted. The plugin merges every live link into
  one stream, so messages carry their device id this far.
- Notes are owned per channel; the pedal applies to the whole device, since MPE
  controllers send it on a different channel than their notes.
- The on-screen pedal is part of the same state. It holds through hardware
  releases and is released when the device is lost.
- The sostenuto pedal holds up whichever dampers are raised when it is pressed,
  as on an acoustic piano. Pressed alone, it catches the keys that are down, and
  their release events wait until it lifts. Pressed while the sustain pedal is
  down, it holds everything, and the sustain release event waits instead.
- Held notes are dropped when the device changes and when the app is
  backgrounded or resumed, because their releases may never arrive.

## State And Event Flow

### Startup flow

1. `appMidiLifecycleProvider` attaches lifecycle observer.
2. `midiDeviceManagerProvider` is created early to install listeners.
3. If auto-reconnect is enabled and last-connected device is known, call
   `tryAutoReconnect(reason: 'startup')`.

### Resume flow

1. Set manager and connection layers to foreground (`setBackgrounded(false)`).
2. Reconcile current connected snapshot with plugin (`reconcileConnectedDevice`)
   to clear stale "connected" state after background.
3. Attempt reconnect (`tryAutoReconnect(reason: 'resume')`).

### Background flow

1. Set manager and connection layers to background.
2. Cancel reconnect/backoff work.
3. Stop scanning (best effort).

## Connection State Machine Notes

- `connected` is driven from manager connected-device stream.
- `connecting` and `retrying` are transient reconnect phases.
- `bluetoothUnavailable` is used for wireless Bluetooth
  permission/adapter/not-ready states.
- `deviceUnavailable` is terminal after max reconnect attempts.
- `error` is used for explicit connect failures.

UI should consume `midiConnectionStatusProvider` for presentation strings.

## Cancellation And Single-Flight Contract

`MidiConnectionNotifier` enforces a strict reconnect contract:

- `_attemptInFlight` allows only one reconnect run at a time.
- Every attempt (`tryAutoReconnect` or `connect`) captures a generation from
  `_attemptGeneration`. A newer attempt, `cancel()`, or `disconnect()` bumps it,
  which releases the in-flight guard at once and leaves the older run stale.
- A stale run re-checks its generation after every await and exits without
  publishing state, clearing the newer attempt's guard, or touching its link.
- An explicit `connect()` supersedes automatic work. User cancel and disconnect
  suppress automatic reconnect until the user connects or reconnects.
- `MidiDeviceManager` tracks native teardown per device. A new connection to a
  device waits for that device's pending teardown first.

This prevents overlapping reconnect runs and stale retry UI after cancel, and
keeps a late result from replacing a newer selection.

When an attempt ends, `_settleAttempt` moves the state out of `connecting` or
`retrying`. The connected-device listener cannot be relied on for this, because
renewing a link that was still up leaves the connected device unchanged.

## Defensive Mechanisms And Why They Exist

### Timeout wrappers

Plugin and BLE operations can hang or stall on some devices/platform states.
Hard timeouts keep state transitions bounded and prevent indefinite
"Connecting...". A device the user picks gets 30 seconds, since the system may
be waiting for an answer to its pairing prompt. Reconnects get 6 per attempt.

### Reconcile-on-resume

iOS can drop BLE links while backgrounded without timely setup events.
Foreground reconciliation ensures stale connected snapshots are corrected before
reconnect decisions.

### Watchdog

Every 60 seconds in the foreground, the manager asks the plugin whether the link
is still up, in case a disconnect event was missed. It does not scan: scan
results never change what the plugin reports about a connection.

### Reconnect target remap

Some platforms can expose the same physical device with a changed id or
transport across sessions. Name/transport hint matching allows reconnect to
recover and updates persisted last-connected id.

### Backoff

Exponential delays reduce retry thrash and battery churn while still giving fast
early recovery attempts.
