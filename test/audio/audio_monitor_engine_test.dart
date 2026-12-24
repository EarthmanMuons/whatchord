import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/features/audio/services/audio_monitor_engine.dart';
import 'package:whatchord_app/features/audio/services/soundfont_synth_isolate.dart';

class _FakeSynth implements SoundFontSynthIsolateClient {
  int silences = 0;

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> noteOn(int midiNote, {required int velocity}) async {}

  @override
  Future<void> noteOff(int midiNote) async {}

  @override
  Future<void> noteOffAll() async {}

  @override
  Future<void> silence() async => silences++;

  @override
  Future<Int16List> renderFrames(int frameCount) async => Int16List(frameCount);

  @override
  Future<void> dispose() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('flutter_pcm_sound/methods');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late _FakeSynth synth;
  late AudioMonitorEngine engine;
  late List<Object> failures;
  late int feeds;
  String? feedError;

  setUp(() async {
    synth = _FakeSynth();
    failures = [];
    feeds = 0;
    feedError = null;
    messenger.setMockMessageHandler('flutter/assets', (_) async => ByteData(1));
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'feed') {
        final code = feedError;
        if (code != null) throw PlatformException(code: code);
        feeds++;
      }
      return true;
    });
    engine = AudioMonitorEngine(
      soundFontAssetPath: 'fake',
      onFailure: failures.add,
      spawnSynth: ({required soundFontData, required sampleRate}) async =>
          synth,
    );
    await engine.start();
    await pumpEventQueue();
  });

  tearDown(() async {
    await engine.stop();
    messenger.setMockMethodCallHandler(channel, null);
    messenger.setMockMessageHandler('flutter/assets', null);
  });

  Future<void> send(String method, Map<String, Object> arguments) async {
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall(method, arguments)),
      null,
    );
    await pumpEventQueue();
  }

  Future<void> requestFrames() =>
      send('OnFeedSamples', {'remaining_frames': 0});

  Future<void> interruption(String event) =>
      send('OnInterruption', {'event': event});

  test('reports a feed that fails', () async {
    feedError = 'AudioTrackError';
    await requestFrames();

    expect(failures, hasLength(1));
  });

  test('does not treat a suspended feed as a failure', () async {
    feedError = 'Suspended';
    await requestFrames();

    expect(failures, isEmpty);
  });

  test('silences notes when interrupted and resumes when advised to', () async {
    await interruption('began');
    expect(synth.silences, 1);

    feeds = 0;
    await interruption('endedShouldResume');
    expect(feeds, greaterThan(0));
  });

  test('waits for a note when not advised to resume', () async {
    await interruption('began');
    feeds = 0;
    await interruption('ended');
    expect(feeds, 0);

    await engine.noteOn(60);
    await pumpEventQueue();
    expect(feeds, greaterThan(0));
  });

  test('keeps trying on new notes if the end is never reported', () async {
    await interruption('began');
    feeds = 0;
    feedError = 'Suspended';
    await engine.noteOn(60);
    await pumpEventQueue();
    expect(feeds, 0);

    feedError = null;
    await engine.noteOn(62);
    await pumpEventQueue();
    expect(feeds, greaterThan(0));
    expect(failures, isEmpty);
  });
}
