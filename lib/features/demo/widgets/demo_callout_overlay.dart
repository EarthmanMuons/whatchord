import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/demo_mode_notifier.dart';
import '../providers/demo_mode_variant_notifier.dart';
import '../providers/demo_sequence_notifier.dart';
import '../providers/demo_tour_targets.dart';

/// The outline drawn around [target]: a little outside it, but never past the
/// edges of [bounds].
@visibleForTesting
RRect calloutOutline(Rect target, Rect bounds) {
  const gap = 5.0;
  const edgeMargin = 3.0;
  final rect = target.inflate(gap).intersect(bounds.deflate(edgeMargin));
  return RRect.fromRectAndRadius(
    rect,
    Radius.circular(math.min(rect.shortestSide / 2, 18)),
  );
}

/// Outlines the elements the current tour step talks about. It never dims or
/// blocks the screen: the painter is wrapped in an [IgnorePointer] so the real
/// widgets underneath stay tappable.
class DemoCalloutOverlay extends ConsumerStatefulWidget {
  const DemoCalloutOverlay({super.key});

  @override
  ConsumerState<DemoCalloutOverlay> createState() => _DemoCalloutOverlayState();
}

class _DemoCalloutOverlayState extends ConsumerState<DemoCalloutOverlay> {
  List<Rect> _targetRects = const [];
  List<DemoTarget> _targets = const [];
  bool _tracking = false;

  /// Measures after every frame while a step has targets. This asks for no
  /// frames of its own, but anything that moves a target draws one.
  void _track() {
    if (_tracking) return;
    _tracking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tracking = false;
      if (!mounted || _targets.isEmpty) return;
      _measure();
      _track();
    });
  }

  void _measure() {
    final overlayBox = context.findRenderObject();
    if (overlayBox is! RenderBox || !overlayBox.hasSize) return;

    final keys = ref.read(demoTourKeysProvider);
    final rects = [
      for (final target in _targets)
        ?_rectOf(target, keys.forTarget(target), overlayBox),
    ];
    if (listEquals(rects, _targetRects)) return;
    setState(() => _targetRects = rects);
  }

  Rect? _rectOf(DemoTarget target, GlobalKey key, RenderBox ancestor) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    final bounds = _boundsIn(ancestor, box, Offset.zero & box.size);

    if (target != DemoTarget.alternatives) {
      return bounds.isEmpty ? null : bounds;
    }

    // The alternatives fill the space they are given, so outline their text,
    // with the room around it that the other targets already include.
    final text = _textBounds(box, ancestor)?.intersect(bounds);
    if (text == null || text.isEmpty) return null;
    return Rect.fromLTRB(
      text.left - 8,
      text.top - 2,
      text.right + 8,
      text.bottom + 2,
    );
  }

  Rect? _textBounds(RenderObject root, RenderBox ancestor) {
    Rect? bounds;
    void visit(RenderObject object) {
      if (object is RenderParagraph) {
        final length = object.text.toPlainText().length;
        final boxes = object.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: length),
        );
        for (final box in boxes) {
          final rect = _boundsIn(ancestor, object, box.toRect());
          bounds = bounds?.expandToInclude(rect) ?? rect;
        }
      }
      object.visitChildren(visit);
    }

    visit(root);
    return bounds;
  }

  Rect _boundsIn(RenderBox ancestor, RenderBox box, Rect rect) =>
      MatrixUtils.transformRect(box.getTransformTo(ancestor), rect);

  @override
  Widget build(BuildContext context) {
    final isInteractiveDemo =
        ref.watch(demoModeProvider) &&
        ref.watch(demoModeVariantProvider) == DemoModeVariant.interactive;
    final targets = ref.watch(
      demoCurrentStepProvider.select((step) => step.targets),
    );

    _targets = isInteractiveDemo ? targets : const [];
    if (_targets.isNotEmpty) _track();

    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _CalloutPainter(
            targets: _targets.isEmpty ? const [] : _targetRects,
            color: Color.lerp(
              cs.error,
              const Color(0xFFE53935),
              isDark ? 0.82 : 0.2,
            )!,
            haloColor: cs.surface.withValues(alpha: isDark ? 0.5 : 0.85),
          ),
        ),
      ),
    );
  }
}

class _CalloutPainter extends CustomPainter {
  const _CalloutPainter({
    required this.targets,
    required this.color,
    required this.haloColor,
  });

  final List<Rect> targets;
  final Color color;
  final Color haloColor;

  @override
  void paint(Canvas canvas, Size size) {
    final halo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = haloColor;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = color;

    for (final target in targets) {
      final outline = calloutOutline(target, Offset.zero & size);
      canvas
        ..drawRRect(outline, halo)
        ..drawRRect(outline, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _CalloutPainter oldDelegate) =>
      !listEquals(oldDelegate.targets, targets) ||
      oldDelegate.color != color ||
      oldDelegate.haloColor != haloColor;
}
