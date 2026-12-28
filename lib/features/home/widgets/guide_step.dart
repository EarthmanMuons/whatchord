import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/layout/layout.dart';
import 'package:whatchord_app/features/onboarding/onboarding.dart';

import 'other_readings.dart';

/// The first-chord guide's current instruction.
class GuideStep extends StatelessWidget {
  const GuideStep({super.key, required this.guide, required this.config});

  final FirstChordGuide guide;
  final AppLayoutConfig config;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final base = Theme.of(context).textTheme.titleMedium!;
    final short = config.isLandscape && !config.isRoomy;
    final scaler = readoutTextScaler(context)
        .clamp(maxScaleFactor: short ? 1.2 : double.infinity);

    final title = Text(
      guide.title,
      textScaler: scaler,
      style: base.copyWith(
        fontSize: (short ? 18 : 22) * config.readoutTextScale,
        fontWeight: FontWeight.w700,
        color: cs.primary,
      ),
    );

    return Semantics(
      container: true,
      liveRegion: true,
      child: Padding(
        padding: EdgeInsets.only(top: short ? 0 : 20, bottom: short ? 0 : 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (guide.isStart) _Underlined(child: title) else title,
            const SizedBox(height: 2),
            Text(
              guide.hint,
              textScaler: scaler,
              style: base.copyWith(
                fontSize: (short ? 15 : 17) * config.readoutTextScale,
                fontWeight: FontWeight.w400,
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Underlines [child] in red as if by hand, drawing the stroke once.
class _Underlined extends StatelessWidget {
  const _Underlined({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color.lerp(
      theme.colorScheme.error,
      const Color(0xFFE53935),
      theme.brightness == Brightness.dark ? 0.82 : 0.2,
    )!;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.of(context).travel(const Duration(milliseconds: 700)),
      curve: const Interval(0.4, 1, curve: Curves.easeOut),
      builder: (context, progress, child) => CustomPaint(
        painter: _UnderlinePainter(color: color, progress: progress),
        child: child,
      ),
      child: Padding(padding: const EdgeInsets.only(bottom: 7), child: child),
    );
  }
}

class _UnderlinePainter extends CustomPainter {
  const _UnderlinePainter({required this.color, required this.progress});

  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0) return;
    final Size(width: w, height: h) = size;
    final stroke = Path()
      ..moveTo(-1, h - 4)
      ..cubicTo(w * 0.3, h - 8, w * 0.55, h - 1, w * 0.72, h - 4)
      ..quadraticBezierTo(w * 0.88, h - 6.5, w + 4, h - 5);
    final metric = stroke.computeMetrics().single;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_UnderlinePainter old) =>
      old.color != color || old.progress != progress;
}
