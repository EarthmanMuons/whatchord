import 'dart:async';

import 'package:flutter/services.dart';

import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';

class EdgeToEdgeController extends StatefulWidget {
  const EdgeToEdgeController({
    super.key,
    this.hideBars = false,
    required this.child,
  });

  /// Hides the system's status and navigation bars.
  final bool hideBars;

  final Widget child;

  @override
  State<EdgeToEdgeController> createState() => _EdgeToEdgeControllerState();
}

class _EdgeToEdgeControllerState extends State<EdgeToEdgeController> {
  @override
  void initState() {
    super.initState();
    _applyMode();
  }

  @override
  void didUpdateWidget(EdgeToEdgeController oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hideBars != widget.hideBars) _applyMode();
  }

  /// Idempotent: safe to call; edge-to-edge aligns with Android 15+ default.
  void _applyMode() => unawaited(
    SystemChrome.setEnabledSystemUIMode(
      widget.hideBars ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    ),
  );

  @override
  Widget build(BuildContext context) {
    // Keep bars transparent so edge-to-edge looks intentional.
    SystemChrome.setSystemUIOverlayStyle(
      systemUiOverlayStyleFor(Theme.of(context).brightness),
    );

    return widget.child;
  }
}
