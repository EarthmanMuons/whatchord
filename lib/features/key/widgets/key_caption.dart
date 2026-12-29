import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/features/theory/theory.dart';

import '../providers/inferred_key_notifier.dart';
import '../providers/key_mode_notifier.dart';

/// The key in quiet text, with the chord's scale degree before it. The key ends
/// at the right edge, so it holds still as degrees come and go.
class KeyCaption extends ConsumerWidget {
  const KeyCaption({super.key, this.textScaleMultiplier = 1.0});

  final double textScaleMultiplier;

  /// Its height at a [textScaleMultiplier] of 1.
  static const height = 36.0;
  static const _fade = Duration(milliseconds: 160);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final auto =
        ref.watch(keyModeProvider) == KeyMode.auto &&
        !ref.watch(tonalityPreviewingProvider);
    final inferred = ref.watch(inferredKeyProvider);
    final selected = ref.watch(selectedTonalityProvider);
    final noteNameSystem = ref.watch(noteNameSystemProvider);

    final tonality = auto ? inferred.displayKey?.tonality : selected;
    final key = keyLabel(
      tonality,
      auto: auto,
      uncertain: !inferred.emphasized,
      noteNameSystem: noteNameSystem,
    );
    // Degrees only mean something in the key beside them.
    final degree = tonality == selected
        ? ref.watch(detectedScaleDegreeAnalysisProvider)
        : null;
    final height = KeyCaption.height * textScaleMultiplier;

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: key.spoken,
      value: degree == null
          ? null
          : scaleDegreeSemanticsValue(
              degree,
              keyName: tonalitySemanticLabel(
                selected,
                noteNameSystem: noteNameSystem,
              ),
            ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: _fade,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.centerRight,
              children: [...previous, ?current],
            ),
            child: degree == null
                ? SizedBox(height: height)
                : Padding(
                    key: ValueKey(degree.romanNumeral),
                    padding: const EdgeInsets.only(right: 20),
                    child: CurrentScaleDegree(
                      analysis: degree,
                      maxHeight: height,
                      textScaleMultiplier: textScaleMultiplier,
                    ),
                  ),
          ),
          if (auto) ...[const AutoKeyMark(), const SizedBox(width: 8)],
          Text(
            key.text,
            maxLines: 1,
            textScaler: MediaQuery.textScalerOf(context)
                .clamp(maxScaleFactor: 1.4),
            style: Theme.of(context).textTheme.labelLarge!.copyWith(
              fontSize: 16 * textScaleMultiplier,
              fontWeight: FontWeight.w600,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
