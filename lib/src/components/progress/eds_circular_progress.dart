import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/eds_theme_scope.dart';
import 'eds_circular_progress_style.dart';

/// Determinate circular progress with no interaction or task lifecycle.
class EdsCircularProgress extends StatelessWidget {
  const EdsCircularProgress({
    super.key,
    required this.progress,
    this.style = const EdsCircularProgressStyle(),
    this.semanticLabel,
  });

  final double progress;
  final EdsCircularProgressStyle style;
  final String? semanticLabel;

  static double normalized(double value) {
    if (!value.isFinite) return 0;
    return value.clamp(0.0, 1.0).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.edsScheme;
    final fraction = normalized(progress);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final chinese = Localizations.maybeLocaleOf(context)?.languageCode == 'zh';
    return Semantics(
      label: semanticLabel ?? (chinese ? '进度' : 'Progress'),
      value: '${(fraction * 100).round()}%',
      child: SizedBox.square(
        dimension: style.resolvedDiameter,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: fraction, end: fraction),
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          builder: (context, value, child) => CustomPaint(
            painter: _RingPainter(
              fraction: value,
              width: style.resolvedWidth,
              startAngle: style.resolvedStartAngle,
              tint: style.tint ?? scheme.brandForeground,
              track: style.trackColor ?? scheme.surfaceSunken,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.fraction,
    required this.width,
    required this.startAngle,
    required this.tint,
    required this.track,
  });

  final double fraction;
  final double width;
  final double startAngle;
  final Color tint;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final diameter = math.min(size.width, size.height);
    if (diameter <= 0) return;
    final stroke = math.min(width, diameter / 8);
    final radius = (diameter - stroke) / 2;
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawCircle(center, radius, paint);
    if (fraction <= 0) return;
    paint
      ..color = tint
      ..strokeCap = StrokeCap.round;
    if (fraction >= 1) {
      canvas.drawCircle(center, radius, paint);
      return;
    }
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle * math.pi / 180,
      fraction * 2 * math.pi,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      fraction != oldDelegate.fraction ||
      width != oldDelegate.width ||
      startAngle != oldDelegate.startAngle ||
      tint != oldDelegate.tint ||
      track != oldDelegate.track;
}
