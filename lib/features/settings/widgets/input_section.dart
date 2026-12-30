import 'dart:async';

import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/audio/audio.dart';
import 'package:whatchord_app/features/midi/midi.dart';

class InputSection extends ConsumerWidget {
  const InputSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final midiStatus = ref.watch(midiConnectionStatusProvider);
    final audioMode = ref.watch(
      audioMonitorSettingsNotifier.select((settings) => settings.mode),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Input', icon: Icons.piano),

        Semantics(
          onTapHint: 'Open MIDI settings',
          child: ListTile(
            title: const Text('MIDI Settings'),
            subtitle: Text(midiStatus.subtitle ?? midiStatus.title),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              unawaited(
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MidiSettingsPage(),
                  ),
                ),
              );
            },
          ),
        ),

        _AudioMonitorModeControl(
          mode: audioMode,
          midiAvailable: midiStatus.phase == MidiConnectionPhase.connected,
          onModeChanged: (mode) {
            unawaited(
              ref.read(audioMonitorSettingsNotifier.notifier).setMode(mode),
            );
          },
        ),

        const _PlaybackVolumeTile(),
      ],
    );
  }
}

class _AudioMonitorModeControl extends StatelessWidget {
  const _AudioMonitorModeControl({
    required this.mode,
    required this.midiAvailable,
    required this.onModeChanged,
  });

  final AudioMonitorMode mode;
  final bool midiAvailable;
  final ValueChanged<AudioMonitorMode> onModeChanged;

  static const String _midiUnavailableMessage =
      'Connect a MIDI device to play through its speakers';

  String get _description => switch (mode) {
    AudioMonitorMode.internal => 'Hear piano sounds through this device',
    AudioMonitorMode.midiOut =>
      'Play previews through the connected MIDI device',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MergeSemantics(
            child: Semantics(
              container: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Audio Monitor', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    _description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            container: true,
            label: 'Audio monitor output',
            hint: midiAvailable
                ? 'Choose internal or MIDI out'
                : 'MIDI out disabled. $_midiUnavailableMessage',
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: LargeText.maxScale,
              child: SegmentedButton<AudioMonitorMode>(
                // Styling comes from the app's segmentedButtonTheme so this toggle
                // shares the selection accent used across the app.
                showSelectedIcon: false,
                segments: [
                  const ButtonSegment(
                    value: AudioMonitorMode.internal,
                    icon: Icon(Icons.volume_up_outlined),
                    label: Text('Internal'),
                  ),
                  ButtonSegment(
                    value: AudioMonitorMode.midiOut,
                    icon: const Icon(Icons.piano_outlined),
                    label: const Text('MIDI Out'),
                    enabled: midiAvailable,
                    tooltip: midiAvailable ? null : _midiUnavailableMessage,
                  ),
                ],
                selected: {mode},
                onSelectionChanged: (selection) =>
                    onModeChanged(selection.first),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaybackVolumeTile extends ConsumerStatefulWidget {
  const _PlaybackVolumeTile();

  @override
  ConsumerState<_PlaybackVolumeTile> createState() =>
      _PlaybackVolumeTileState();
}

class _PlaybackVolumeTileState extends ConsumerState<_PlaybackVolumeTile> {
  bool _isAdjustingAudioVolume = false;
  Timer? _audioVolumeLabelDismissTimer;
  Timer? _volumePreviewDebounceTimer;

  static const int _volumePreviewMidiNote = 60;
  static const Duration _sliderVolumePreviewDebounce = Duration(
    milliseconds: 250,
  );

  // Cached so dispose() can cancel preview notes without touching ref, which is
  // unsafe once the widget is being unmounted.
  late final AudioMonitorNotifier _audioMonitor;

  @override
  void initState() {
    super.initState();
    _audioMonitor = ref.read(audioMonitorNotifier.notifier);
  }

  @override
  void dispose() {
    _audioVolumeLabelDismissTimer?.cancel();
    _volumePreviewDebounceTimer?.cancel();
    _audioMonitor.cancelPreviewNotes();
    super.dispose();
  }

  void _scheduleVolumePreview(Duration debounce) {
    _volumePreviewDebounceTimer?.cancel();
    final monitor = ref.read(audioMonitorNotifier.notifier);
    monitor.cancelPreviewNotes();
    _volumePreviewDebounceTimer = Timer(debounce, () {
      _volumePreviewDebounceTimer = null;
      if (!mounted) return;
      monitor.playVolumePreviewNote(_volumePreviewMidiNote);
    });
  }

  void _showCurrentVolume() {
    _showAudioVolumePercentLabel();
    _scheduleVolumeLabelDismiss();
  }

  void _showAudioVolumePercentLabel() {
    _audioVolumeLabelDismissTimer?.cancel();
    _audioVolumeLabelDismissTimer = null;
    if (_isAdjustingAudioVolume) return;
    setState(() => _isAdjustingAudioVolume = true);
  }

  void _scheduleVolumeLabelDismiss() {
    _audioVolumeLabelDismissTimer?.cancel();
    _audioVolumeLabelDismissTimer = Timer(
      const Duration(milliseconds: 900),
      () {
        if (!mounted) return;
        setState(() => _isAdjustingAudioVolume = false);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final audioSettings = ref.watch(audioMonitorSettingsNotifier);
    final audioVolumePercent = (audioSettings.volume * 100).round();

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Wrap(
        children: [
          Semantics(
            container: true,
            button: true,
            onTapHint: 'Show current playback volume',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _showCurrentVolume,
              child: const Text('Playback Volume'),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: audioSettings.muted
                ? const Text(' Muted', key: ValueKey<String>('muted'))
                : _isAdjustingAudioVolume
                ? Text(
                    ' $audioVolumePercent%',
                    key: ValueKey<int>(audioVolumePercent),
                  )
                : const SizedBox.shrink(key: ValueKey<String>('off')),
          ),
        ],
      ),
      subtitle: Semantics(
        container: true,
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: SizedBox(
            height: 48,
            child: Row(
              children: [
                _AudioMuteButton(
                  muted: audioSettings.muted,
                  onPressed: () {
                    unawaited(
                      ref
                          .read(audioMonitorSettingsNotifier.notifier)
                          .setMuted(!audioSettings.muted),
                    );
                    unawaited(HapticFeedback.selectionClick());
                  },
                ),
                Expanded(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: audioSettings.muted ? 0.38 : 1,
                    child: IgnorePointer(
                      ignoring: audioSettings.muted,
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          tickMarkShape: SliderTickMarkShape.noTickMark,
                        ),
                        child: MergeSemantics(
                          child: Semantics(
                            label: 'Playback volume',
                            child: Slider(
                              value: audioSettings.volume,
                              min: 0,
                              max: 1,
                              divisions: 20,
                              onChangeStart: (_) {
                                _showAudioVolumePercentLabel();
                              },
                              onChangeEnd: (_) {
                                _scheduleVolumeLabelDismiss();
                              },
                              onChanged: (value) {
                                _showAudioVolumePercentLabel();
                                unawaited(
                                  ref
                                      .read(
                                        audioMonitorSettingsNotifier.notifier,
                                      )
                                      .setVolume(value),
                                );
                                _scheduleVolumePreview(
                                  _sliderVolumePreviewDebounce,
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AudioMuteButton extends StatelessWidget {
  const _AudioMuteButton({required this.muted, required this.onPressed});

  final bool muted;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onPressed,
      tooltip: muted ? 'Unmute playback' : 'Mute playback',
      isSelected: muted,
      icon: const Icon(Icons.volume_off_outlined),
      style: IconButton.styleFrom(
        foregroundColor: muted ? cs.onPrimaryContainer : cs.outline,
        backgroundColor: muted ? cs.primaryContainer : cs.surfaceContainerLow,
        side: BorderSide(
          color: muted ? cs.primary : cs.outlineVariant.withValues(alpha: 0.70),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        fixedSize: const Size(48, 40),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    );
  }
}
