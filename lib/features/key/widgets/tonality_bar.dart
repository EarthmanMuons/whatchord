import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/features/demo/demo.dart';
import 'package:whatchord_app/features/settings/settings.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import '../pages/key_page.dart';
import '../providers/inferred_key_notifier.dart';
import '../providers/key_mode_notifier.dart';

class TonalityBar extends ConsumerWidget {
  const TonalityBar({
    super.key,
    required this.height,
    this.horizontalInset = 16,
    this.textScaleMultiplier = 1.0,
    this.showAllDegrees = false,
    this.onScaleDegreesTap,
    this.scaleDegreeAnalysis,
    this.useDetectedScaleDegrees = true,
  });

  final double height;
  final double horizontalInset;
  final double textScaleMultiplier;
  final bool showAllDegrees;
  final VoidCallback? onScaleDegreesTap;

  /// Scale degrees to render when [useDetectedScaleDegrees] is false; the
  /// Explore page passes its example chord's analysis instead of the live
  /// detection.
  final ScaleDegreeAnalysis? scaleDegreeAnalysis;
  final bool useDetectedScaleDegrees;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The demo sets its own key and is not listened to.
    final autoKey =
        ref.watch(keyModeProvider) == KeyMode.auto &&
        !ref.watch(demoModeProvider);
    // Watching here is what activates live key detection; the inferred state
    // stays warm for the Key page's auto view even in manual mode.
    final inferred = ref.watch(inferredKeyProvider);
    return TonalityBarView(
      height: height,
      horizontalInset: horizontalInset,
      textScaleMultiplier: textScaleMultiplier,
      showAllDegrees: showAllDegrees,
      tonality: ref.watch(selectedTonalityProvider),
      scaleDegreeAnalysis: useDetectedScaleDegrees
          ? ref.watch(detectedScaleDegreeAnalysisProvider)
          : scaleDegreeAnalysis,
      onScaleDegreesTap: onScaleDegreesTap,
      autoKey: autoKey,
      autoKeyTonality: inferred.displayKey?.tonality,
      autoKeyUncertain: inferred.displayKey != null && !inferred.emphasized,
      onOpenPicker: () =>
          unawaited(Navigator.of(context).push(KeyPage.route())),
      onEnsembleTap: () => unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const SettingsPage(scrollToPlayingMode: true),
          ),
        ),
      ),
    );
  }
}
