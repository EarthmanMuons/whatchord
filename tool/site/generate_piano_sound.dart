// Plays the website's piano notes through the app's own synth and SoundFont,
// then packs them into one MP3 with ffmpeg. See docs/site/README.md.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:whatchord_app/features/audio/services/soundfont_synth.dart';

// The same layout as docs/site/public/js/sound.js, which bends each note to
// cover its neighbors.
const _firstNote = 24;
const _lastNote = 102;
const _noteStep = 6;
const _slotSeconds = 5;

const _sampleRate = 44100;
const _leadSeconds = 0.1;
const _fadeSeconds = 1.0;
const _peak = 0.9;

Future<void> main() async {
  final soundFont = File(
    'assets/soundfonts/generaluser-gs-v2.0.2-grand-piano.sf2',
  ).readAsBytesSync();
  final out = File('docs/site/public/audio/piano.mp3')
    ..parent.createSync(recursive: true);

  final samples = <double>[
    for (var note = _firstNote; note <= _lastNote; note += _noteStep)
      ..._render(soundFont, note),
  ];
  final loudest = samples.fold(0.0, (most, s) => max(most, s.abs()));
  final pcm = Int16List.fromList([
    for (final sample in samples) (sample / loudest * _peak * 32767).round(),
  ]);

  final ffmpeg = await Process.start('ffmpeg', [
    ...['-hide_banner', '-loglevel', 'error', '-y'],
    ...['-f', 's16le', '-ar', '$_sampleRate', '-ac', '1', '-i', 'pipe:0'],
    ...['-codec:a', 'libmp3lame', '-q:a', '5'],
    ...['-map_metadata', '-1', '-fflags', '+bitexact', out.path],
  ]);
  final errors = stderr.addStream(ffmpeg.stderr);
  ffmpeg.stdin.add(pcm.buffer.asUint8List());
  await ffmpeg.stdin.close();
  await errors;
  if (await ffmpeg.exitCode != 0) {
    throw StateError('ffmpeg could not encode the piano.');
  }
  stdout.writeln('${out.path}, ${(out.lengthSync() / 1024).ceil()} KB');
}

// One slot: a short silence, then the note, faded out before the next slot.
List<double> _render(Uint8List soundFont, int note) {
  final synth = SoundFontSynth(
    soundFontData: soundFont,
    sampleRate: _sampleRate,
  );
  final lead = (_leadSeconds * _sampleRate).round();
  final length = _slotSeconds * _sampleRate - lead;
  synth.noteOn(note);
  final pcm = synth.renderFrames(length).buffer.asInt16List();
  final fade = (_fadeSeconds * _sampleRate).round();
  return [
    ...List.filled(lead, 0.0),
    for (var i = 0; i < length; i++) pcm[i] * min(1, (length - i) / fade),
  ];
}
