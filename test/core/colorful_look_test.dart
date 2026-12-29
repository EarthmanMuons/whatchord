import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';

void main() {
  for (final palette in AppPalette.values) {
    group('colorful ${palette.name}', () {
      final theme = buildAppTheme(palette: palette, look: AppLook.colorful);
      final cs = theme.colorScheme;
      final chord = theme.extension<ChordColors>()!;

      test('text reads on every background', () {
        for (final (ink, page) in [
          for (final page in [
            cs.surface,
            cs.surfaceContainerLowest,
            cs.surfaceContainerLow,
            cs.surfaceContainer,
            cs.surfaceContainerHigh,
            cs.surfaceContainerHighest,
            cs.secondaryContainer,
          ]) ...[(cs.onSurface, page), (cs.onSurfaceVariant, page)],
          (cs.primary, cs.surface),
          (cs.error, cs.surface),
          (cs.onPrimary, cs.primary),
          (cs.onPrimaryContainer, cs.primaryContainer),
          (cs.onInverseSurface, cs.inverseSurface),
          (cs.inversePrimary, cs.inverseSurface),
          (chord.bass, cs.surface),
        ]) {
          expect(_contrast(ink, page), greaterThan(4.5), reason: '$ink $page');
        }
      });

      test('the root is brightest and the bass quietest', () {
        expect(chord.root, Colors.white);
        expect(
          chord.detail.computeLuminance(),
          inExclusiveRange(
            chord.bass.computeLuminance(),
            chord.root.computeLuminance(),
          ),
        );
      });

      test('the piano looks as it does in the light look', () {
        expect(
          theme.extension<LookColors>()!.piano,
          colorSchemeFor(palette, Brightness.light),
        );
      });
    });
  }
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance() + 0.05;
  final lb = b.computeLuminance() + 0.05;
  return la > lb ? la / lb : lb / la;
}
