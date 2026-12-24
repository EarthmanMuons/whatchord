import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/core/audio/soundfont_assets.dart';
import 'package:whatchord_app/features/audio/services/soundfont_synth.dart';

void main() {
  test('silence leaves no release or reverb, and later notes sound', () {
    final synth = SoundFontSynth(
      soundFontData: File(SoundFontAssets.defaultPiano).readAsBytesSync(),
      sampleRate: 44100,
    );
    // Whole synth blocks, so that each render starts on a block boundary.
    Int16List render() => synth.renderFrames(64 * 64).buffer.asInt16List();

    synth.noteOn(60);
    final first = render();
    expect(first, contains(isNot(0)));

    synth.silence();
    expect(render(), everyElement(0));

    synth.noteOn(60);
    expect(render(), first);
  });
}
