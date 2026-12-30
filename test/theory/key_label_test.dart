import 'package:flutter_test/flutter_test.dart';

import 'package:whatchord/whatchord.dart';

import 'package:whatchord_app/features/theory/presentation/services/key_label.dart';

void main() {
  test('a key is read aloud starting with the words on screen', () {
    for (final auto in [false, true]) {
      for (final tonality in [
        if (auto) null,
        const Tonality(Tonic.c, TonalityMode.major),
      ]) {
        final key = keyLabel(
          tonality,
          auto: auto,
          uncertain: false,
          noteNameSystem: NoteNameSystem.international,
        );
        expect(key.spoken, startsWith(key.text));
      }
    }
  });
}
