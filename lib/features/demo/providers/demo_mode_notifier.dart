import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:whatchord_app/core/providers/app_look_notifier.dart';
import 'package:whatchord_app/features/theory/theory.dart';

import 'demo_mode_variant_notifier.dart';
import 'demo_sequence_notifier.dart';

final demoModeProvider = NotifierProvider<DemoModeNotifier, bool>(
  DemoModeNotifier.new,
);

class DemoModeNotifier extends Notifier<bool> {
  Timer? _autoAdvanceTimer;

  static const Duration _autoAdvanceInterval = Duration(milliseconds: 2000);

  @override
  bool build() {
    ref.onDispose(_cancelAutoAdvance);
    return false; // Default to off.
  }

  void _cancelAutoAdvance() {
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = null;
  }

  void _updateAutoAdvance() {
    final isAnimation =
        ref.read(demoModeVariantProvider) == DemoModeVariant.animation;
    if (state && isAnimation) {
      _autoAdvanceTimer ??= Timer.periodic(_autoAdvanceInterval, (_) {
        ref.read(demoSequenceProvider.notifier).next();
        applyCurrentStep();
      });
    } else {
      _cancelAutoAdvance();
    }
  }

  void setEnabled(bool v) {
    setEnabledFor(enabled: v, variant: ref.read(demoModeVariantProvider));
  }

  void toggle() => setEnabled(!state);

  void setEnabledFor({
    required bool enabled,
    required DemoModeVariant variant,
  }) {
    final variantNotifier = ref.read(demoModeVariantProvider.notifier);
    final currentVariant = ref.read(demoModeVariantProvider);

    if (!enabled) {
      if (state) {
        _exitDemo();
      }
      variantNotifier.setVariant(variant);
      state = false;
      return;
    }

    if (!state) {
      variantNotifier.setVariant(variant);
      _enterDemo();
      state = true;
      _updateAutoAdvance();
      return;
    }

    if (variant != currentVariant) {
      variantNotifier.setVariant(variant);
      ref.read(demoSequenceProvider.notifier).reset();
      unawaited(Future<void>.microtask(applyCurrentStep));
      _updateAutoAdvance();
    }
  }

  void applyCurrentStep() {
    if (!state) return;

    final step = ref.read(demoCurrentStepProvider);

    // Previewed rather than set, so nothing the demo shows is ever saved.
    if (step.look case final look?) {
      ref.read(appLookProvider.notifier).preview(look);
    }
    if (step.tonality case final tonality?) {
      ref
          .read(selectedTonalityProvider.notifier)
          .preview(tonality, TonalityPreview.demo);
    }
  }

  void _enterDemo() {
    // Important: apply AFTER providers have finished building.
    unawaited(Future<void>.microtask(applyCurrentStep));
  }

  void _exitDemo() {
    _cancelAutoAdvance();
    ref.read(appLookProvider.notifier).endPreview();
    ref
        .read(selectedTonalityProvider.notifier)
        .endPreview(TonalityPreview.demo);

    // Reset demo sequence so next session starts clean.
    ref.read(demoSequenceProvider.notifier).reset();
  }
}
