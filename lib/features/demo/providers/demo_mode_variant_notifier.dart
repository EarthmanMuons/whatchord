import 'package:flutter_riverpod/flutter_riverpod.dart';

enum DemoModeVariant { screenshot, animation }

final demoModeVariantProvider =
    NotifierProvider<DemoModeVariantNotifier, DemoModeVariant>(
      DemoModeVariantNotifier.new,
    );

class DemoModeVariantNotifier extends Notifier<DemoModeVariant> {
  @override
  DemoModeVariant build() => DemoModeVariant.screenshot;

  void setVariant(DemoModeVariant variant) {
    if (variant == state) return;
    state = variant;
  }
}
