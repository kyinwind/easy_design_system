import 'package:flutter/foundation.dart';

/// Pure font-size policy independent of editor widgets.
@immutable
class EdsFontScale {
  const EdsFontScale({
    this.defaultSize = 13,
    this.minimumSize = 11,
    this.maximumSize = 40,
    this.step = 1,
  });

  static const body = EdsFontScale();

  final double defaultSize;
  final double minimumSize;
  final double maximumSize;
  final double step;

  bool get hasValidBounds =>
      minimumSize.isFinite &&
      maximumSize.isFinite &&
      minimumSize > 0 &&
      maximumSize >= minimumSize;

  double get _fallback =>
      defaultSize.isFinite && defaultSize > 0 ? defaultSize : 13;

  double get resolvedStep => step.isFinite && step > 0 ? step : 1;

  double clamp(double size) {
    if (!hasValidBounds) return _fallback;
    final value = size.isFinite && size > 0 ? size : _fallback;
    return value.clamp(minimumSize, maximumSize).toDouble();
  }

  double increased(double size) => clamp(clamp(size) + resolvedStep);

  double decreased(double size) => clamp(clamp(size) - resolvedStep);

  double get resetSize => clamp(defaultSize);
}
