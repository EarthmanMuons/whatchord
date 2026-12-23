import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import 'package:flutter_pcm_sound/flutter_pcm_sound.dart';

import '../audio_debug.dart';

class PcmOutput {
  PcmOutput({
    required this.sampleRate,
    required this.channelCount,
    required this.feedThresholdFrames,
  });

  final int sampleRate;
  final int channelCount;
  final int feedThresholdFrames;

  static const bool _debugLog = audioDebug;

  bool _initialized = false;

  Future<void> initialize({
    required Future<void> Function(int remainingFrames) onFeed,
    required void Function(PcmInterruption interruption) onInterruption,
  }) async {
    if (_initialized) return;
    if (_debugLog) {
      debugPrint(
        '[AUDIO_PCM] initialize sr=$sampleRate ch=$channelCount threshold=$feedThresholdFrames',
      );
    }

    FlutterPcmSound.setFeedCallback((remainingFrames) {
      unawaited(onFeed(remainingFrames));
    });
    FlutterPcmSound.setInterruptionCallback(onInterruption);
    await FlutterPcmSound.setLogLevel(LogLevel.none);
    await FlutterPcmSound.setup(
      sampleRate: sampleRate,
      channelCount: channelCount,
      iosAudioCategory: IosAudioCategory.playback,
      iosAllowBackgroundAudio: false,
    );
    await FlutterPcmSound.setFeedThreshold(feedThresholdFrames);

    _initialized = true;
  }

  void start() {
    if (!_initialized) return;
    FlutterPcmSound.start();
  }

  Future<void> feed(Int16List monoFrames) async {
    if (!_initialized || monoFrames.isEmpty) return;
    await FlutterPcmSound.feed(
      PcmArrayInt16(bytes: ByteData.sublistView(monoFrames)),
    );
  }

  Future<void> release() async {
    if (!_initialized) return;
    FlutterPcmSound.setFeedCallback(null);
    FlutterPcmSound.setInterruptionCallback(null);
    await FlutterPcmSound.release();
    _initialized = false;
  }
}
