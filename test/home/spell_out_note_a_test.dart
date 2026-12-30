import 'package:flutter/semantics.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord_app/features/home/widgets/chord_readout.dart';

void main() {
  List<(int, int)> letters(String label) => [
    for (final attribute in spellOutNoteA(label).attributes)
      (attribute.range.start, attribute.range.end),
  ];

  test('marks each note A and nothing else', () {
    expect(letters('A minor'), [(0, 1)]);
    expect(letters('F major over A'), [(13, 14)]);
    expect(letters('A flat augmented'), [(0, 1)]);
    expect(letters('C Added ninth'), isEmpty);
  });

  test('keeps the words', () {
    expect(spellOutNoteA('A minor').string, 'A minor');
    expect(
      spellOutNoteA('A minor').attributes.single,
      isA<SpellOutStringAttribute>(),
    );
  });
}
