enum EdsValuePickerStyle { compact, ruler, popover }

enum EdsRulerBoundsPlacement { top, bottom, hidden }

/// Presentation options are independent of the numeric scale.
class EdsRulerConfiguration {
  const EdsRulerConfiguration({
    this.showsValue = true,
    this.showsStepButtons = true,
    this.boundsPlacement = EdsRulerBoundsPlacement.bottom,
    this.showsTickLabels = true,
    this.showsUnit = true,
    this.showsBackground = true,
    this.rulerHeight = 54,
    this.tickSpacing = 12,
    this.majorTickInterval = 5,
    this.fadesEdges = false,
  });

  static const standard = EdsRulerConfiguration();
  static const compact = EdsRulerConfiguration(
    boundsPlacement: EdsRulerBoundsPlacement.top,
    rulerHeight: 44,
  );
  static const minimal = EdsRulerConfiguration(
    showsValue: false,
    showsStepButtons: false,
    boundsPlacement: EdsRulerBoundsPlacement.hidden,
    showsBackground: false,
    rulerHeight: 44,
  );

  final bool showsValue;
  final bool showsStepButtons;
  final EdsRulerBoundsPlacement boundsPlacement;
  final bool showsTickLabels;
  final bool showsUnit;
  final bool showsBackground;
  final double rulerHeight;
  final double tickSpacing;
  final int majorTickInterval;
  final bool fadesEdges;

  double get resolvedHeight {
    final height = rulerHeight.isFinite ? rulerHeight : 54.0;
    return height.clamp(showsTickLabels ? 32.0 : 16.0, 200.0).toDouble();
  }

  double get resolvedSpacing {
    final spacing = tickSpacing.isFinite ? tickSpacing : 12.0;
    return spacing.clamp(4.0, 100.0).toDouble();
  }

  int get resolvedMajorInterval =>
      majorTickInterval < 1 ? 1 : majorTickInterval;
}
