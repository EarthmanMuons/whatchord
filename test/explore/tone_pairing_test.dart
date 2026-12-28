import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/features/explore/services/tone_pairing.dart';

void main() {
  test('adds a seventh at the end', () {
    expect(pairTones([0, 4, 7], [0, 4, 7, 10]), [
      (0, 0),
      (1, 1),
      (2, 2),
      (null, 3),
    ]);
  });

  test('changes the third in place while adding a seventh', () {
    expect(pairTones([0, 4, 7], [0, 3, 7, 10]), [
      (0, 0),
      (1, 1),
      (2, 2),
      (null, 3),
    ]);
  });

  test('removes the tones a smaller scale leaves out', () {
    expect(pairTones([0, 2, 4, 5, 7, 9, 11], [0, 2, 4, 7, 9]), [
      (0, 0),
      (1, 1),
      (2, 2),
      (3, null),
      (4, 3),
      (5, 4),
      (6, null),
    ]);
  });

  test('inserts a tone in the middle', () {
    expect(pairTones([0, 4, 7], [0, 2, 4, 7]), [
      (0, 0),
      (null, 1),
      (1, 2),
      (2, 3),
    ]);
  });

  test('pairs rows of the same length by position', () {
    expect(pairTones([0, 4, 7], [4, 7, 11]), [(0, 0), (1, 1), (2, 2)]);
  });

  test('handles empty rows', () {
    expect(pairTones([], [0]), [(null, 0)]);
    expect(pairTones([0], []), [(0, null)]);
    expect(pairTones([], []), isEmpty);
  });
}
