import 'dart:math' as math;

import 'package:flutter/painting.dart';

enum EdsProgressButtonState { idle, running, paused, completed }

enum EdsProgressValuePlacement { top, center, bottom, hidden }

/// Geometry and theme overrides shared by both circular progress widgets.
/// The starting angle is in degrees, clockwise from the positive x-axis.
class EdsCircularProgressStyle {
  const EdsCircularProgressStyle({
    this.diameter = 160,
    this.ringWidth = 6,
    this.ringSpacing = 10,
    this.tint,
    this.trackColor,
    this.idleBackground,
    this.runningBackground,
    this.pausedBackground,
    this.completedBackground,
    this.startAngle = -90,
  });

  final double diameter;
  final double ringWidth;
  final double ringSpacing;
  final Color? tint;
  final Color? trackColor;
  final Color? idleBackground;
  final Color? runningBackground;
  final Color? pausedBackground;
  final Color? completedBackground;
  final double startAngle;

  double get resolvedDiameter =>
      diameter.isFinite ? math.max(44.0, diameter) : 160;

  double get resolvedWidth {
    final width = ringWidth.isFinite ? ringWidth : 6.0;
    return width.clamp(1.0, resolvedDiameter / 8).toDouble();
  }

  double get resolvedSpacing {
    final spacing = ringSpacing.isFinite ? ringSpacing : 10.0;
    return spacing.clamp(0.0, resolvedDiameter / 8).toDouble();
  }

  double get innerDiameter =>
      resolvedDiameter - 2 * (resolvedWidth + resolvedSpacing);

  double get resolvedStartAngle => startAngle.isFinite ? startAngle : -90;
}
