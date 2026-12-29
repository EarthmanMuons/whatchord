import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';

import '../../providers/pedal_state_provider.dart';
import 'pedal_indicator.dart';

/// The sustain mark while it is held on by a tap, to let go of it where
/// [InputDisplay] is not shown.
class LatchedPedal extends ConsumerWidget {
  const LatchedPedal({super.key, this.visualScaleMultiplier = 1.0});

  final double visualScaleMultiplier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FadeIn(
      visible: ref.watch(pedalLatchedProvider),
      child: SizedBox(
        height: 48,
        child: PedalIndicator(visualScaleMultiplier: visualScaleMultiplier),
      ),
    );
  }
}
