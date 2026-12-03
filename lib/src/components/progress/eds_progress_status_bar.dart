import 'package:flutter/material.dart';

import '../../primitives/eds_font.dart';
import '../../theme/eds_theme_scope.dart';

/// Full-width status message with a proportional translucent progress fill.
/// A missing or non-finite fraction displays indeterminate progress.
class EdsProgressStatusBar extends StatelessWidget {
  const EdsProgressStatusBar(
    this.message, {
    required this.fractionCompleted,
    this.tint,
    this.fillOpacity = 0.20,
    super.key,
  });

  final String message;
  final double? fractionCompleted;
  final Color? tint;
  final double fillOpacity;

  static double? normalizedFraction(double? fraction) {
    if (fraction == null || !fraction.isFinite) return null;
    return fraction.clamp(0.0, 1.0).toDouble();
  }

  static double normalizedOpacity(double opacity) {
    if (!opacity.isFinite) return 0.20;
    return opacity.clamp(0.0, 1.0).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    final fraction = normalizedFraction(fractionCompleted);
    final color = tint ?? scheme.brandForeground;
    final opacity = normalizedOpacity(fillOpacity);
    final percent = fraction == null ? null : '${(fraction * 100).round()}%';
    return Semantics(
      label: message,
      value: percent,
      liveRegion: true,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(tokens.radius.sm),
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(color: scheme.surfaceSunken),
            ),
            if (fraction != null)
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: fraction,
                  child: ColoredBox(
                    color: color.withValues(alpha: opacity),
                  ),
                ),
              ),
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: tokens.controlSize.buttonHeight,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: tokens.spacing.sm,
                  vertical: tokens.spacing.xs,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (fraction == null) ...[
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: color,
                        ),
                      ),
                      SizedBox(width: tokens.spacing.xs),
                    ],
                    Flexible(
                      child: Text(
                        message,
                        textAlign: TextAlign.center,
                        style: tokens.typography
                            .edsTextStyle(EdsFontRole.body)
                            .copyWith(color: scheme.foregroundPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
