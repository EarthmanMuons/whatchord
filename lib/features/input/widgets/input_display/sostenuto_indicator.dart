import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';

import '../../providers/pedal_state_provider.dart';
import 'pedal_indicator.dart';

/// Shows the sostenuto pedal once a device uses one. It sits left of the
/// sustain pedal, as on a piano.
class SostenutoIndicator extends ConsumerWidget {
  const SostenutoIndicator({super.key, this.visualScaleMultiplier = 1.0});

  final double visualScaleMultiplier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDown = ref.watch(inputSostenutoDownProvider);
    if (isDown == null) return const SizedBox.shrink();

    return Semantics(
      label: 'Sostenuto pedal',
      value: isDown ? 'Held' : 'Released',
      child: Tooltip(
        message: 'Sostenuto pedal',
        excludeFromSemantics: true,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: isDown ? 1 : 0),
          duration: Motion.of(context)
              .travel(const Duration(milliseconds: 120)),
          curve: Curves.easeOutCubic,
          builder: (context, press, child) => Opacity(
            opacity: lerpDouble(0.25, 1, press)!,
            child: Transform.translate(
              offset: Offset(0, lerpDouble(-9, -1, press)!),
              child: child,
            ),
          ),
          child: SvgPicture.asset(
            'assets/glyphs/keyboard_pedal_sost.svg',
            height: PedalIndicator.glyphSizeFor(
              context,
              visualScaleMultiplier: visualScaleMultiplier,
            ),
            colorFilter: ColorFilter.mode(
              Theme.of(context).colorScheme.onSurfaceVariant,
              BlendMode.srcIn,
            ),
          ),
        ),
      ),
    );
  }
}
