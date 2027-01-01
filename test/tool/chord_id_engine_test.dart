import 'package:flutter_test/flutter_test.dart';

import '../../tool/src/chord_id_engine.dart';

void main() {
  test('includes academic names in candidate output', () {
    final result = identifyChord('C E G');

    expect(result.candidates.first.academicName, 'C major');
    expect(result.candidates.first.toJson()['academicName'], 'C major');
  });

  test('separates chord tones and also-played input tones', () {
    // The major seventh clashes with C7's flat seventh, so the candidate
    // carries it as an also-played tone rather than a chord member.
    final result = identifyChord('C E G Bb B');
    final dominant = result.candidates.firstWhere(
      (candidate) => candidate.symbol == 'C7',
    );

    expect(dominant.chordTones, 'C E G B♭');
    expect(dominant.alsoPlayedNotes, 'B');
    expect(dominant.toJson()['chordTones'], 'C E G B♭');
    expect(dominant.toJson()['alsoPlayedNotes'], 'B');
  });

  test('orders recognized tones by chord degree', () {
    final result = identifyChord('C E G Bb D');
    final suspended = result.candidates.firstWhere(
      (candidate) => candidate.symbol == 'D9sus4(♭13)/C',
    );

    expect(suspended.chordTones, 'D G C E B♭');
  });

  test('accepts hyphen-delimited note lists', () {
    final result = identifyChord('B-F#-D#-E#-G#-C#');

    expect(result.ok, isTrue);
    expect(result.notes, ['B', 'F♯', 'D♯', 'E♯', 'G♯', 'C♯']);
  });

  test('returns the accepted MIDI numbers, lowest first', () {
    final result = identifyChord('76-36, 55 128 55');

    expect(result.midi, [36, 55, 76]);
    expect(result.pitchClasses, unorderedEquals([0, 4, 7]));
    expect(result.warnings.single, contains('128'));
  });

  test('returns no MIDI numbers when a note was given by name', () {
    expect(identifyChord('36 E G').midi, isEmpty);
  });

  test('counts enharmonic spellings as one pitch class', () {
    expect(identifyChord('C D# Eb').pitchClasses, [0, 3]);
  });

  group('identifyChord with one or two notes', () {
    (String, String)? read(String notes, {String key = 'C:maj'}) {
      final result = identifyChord(notes, key: key);
      expect(result.candidates.isEmpty, result.reading != null);
      final reading = result.reading;
      return reading == null ? null : (reading.symbol, reading.academicName);
    }

    test('names a single note', () {
      expect(read('C'), ('C', 'Note'));
      expect(read('Eb'), ('E♭', 'Note'));
      expect(read('61', key: 'F:maj'), ('D♭', 'Note'));
    });

    test('names an interval up from the lower note', () {
      expect(read('C E'), ('C→E', 'Major 3rd'));
      expect(read('E C'), ('E→C', 'Minor 6th'));
      expect(read('C C'), ('C→C', 'Perfect octave'));
    });

    test('keeps the octaves of MIDI numbers', () {
      expect(read('76 60'), ('C→E', 'Major 10th'));
      expect(read('60 72'), ('C→C', 'Perfect octave'));
    });

    test('keeps written note names that fit the interval', () {
      expect(read('Eb Ab'), ('E♭→A♭', 'Perfect 4th'));
      expect(read('D# G'), ('E♭→G', 'Major 3rd'));
    });

    test('counts a repeated MIDI number once', () {
      expect(read('60 60 60'), ('C', 'Note'));
      expect(read('60 64 60'), ('C→E', 'Major 3rd'));
    });

    test('names a chord once an octave makes three notes', () {
      expect(read('C G C'), isNull);
      expect(identifyChord('C G C').candidates.first.symbol, 'C5');
      expect(identifyChord('60 67 72').candidates.first.symbol, 'C5');
    });

    test('names one note in several octaves as that note', () {
      expect(read('C C C'), ('C', 'Note'));
      expect(read('48 60 72'), ('C', 'Note'));
    });
  });

  group('identifyChord input limits', () {
    test('accepts up to 512 characters', () {
      final notes =
          '${List<String>.filled(maxChordIdInputCharacters - 1, ' ').join()}C';

      final result = identifyChord(notes);

      expect(result.ok, isTrue);
    });

    test('rejects more than 512 characters before parsing', () {
      final notes = List<String>.filled(
        maxChordIdInputCharacters + 1,
        'C',
      ).join();

      final result = identifyChord(notes);

      expect(result.ok, isFalse);
      expect(
        result.errors,
        contains('Input is too long. Enter no more than 512 characters.'),
      );
    });

    test('accepts up to 128 note tokens', () {
      final notes = List<String>.filled(maxChordIdNoteTokens, 'C').join(' ');

      final result = identifyChord(notes);

      expect(result.ok, isTrue);
    });

    test('rejects more than 128 note tokens', () {
      final notes = List<String>.filled(
        maxChordIdNoteTokens + 1,
        'C',
      ).join(' ');

      final result = identifyChord(notes);

      expect(result.ok, isFalse);
      expect(
        result.errors,
        contains(
          'Too many notes. Enter no more than 128 note names or MIDI numbers.',
        ),
      );
    });

    test('bounds unrecognized-token diagnostics', () {
      final result = identifyChord(
        'C invalid_token_that_is_far_too_long_to_echo_in_full '
        'invalid2 invalid3 invalid4 invalid5 invalid6',
      );

      expect(result.ok, isTrue);
      expect(result.warnings.single, contains('...'));
      expect(result.warnings.single, contains('and 1 more'));
      expect(
        result.warnings.single,
        isNot(contains('invalid_token_that_is_far_too_long_to_echo_in_full')),
      );
    });
  });
}
