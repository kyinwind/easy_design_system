import 'package:flutter/foundation.dart';

import 'eds_font_scale.dart';

/// Observable font size, reusable by host editors as well as EdsTextEditor.
/// The owner must dispose this controller.
class EdsFontZoomController extends ChangeNotifier {
  EdsFontZoomController({
    this.scale = EdsFontScale.body,
    double? fontSize,
    this.onChanged,
  }) : _fontSize = scale.clamp(fontSize ?? scale.defaultSize);

  final EdsFontScale scale;
  ValueChanged<double>? onChanged;
  double _fontSize;

  double get fontSize => _fontSize;

  void setFontSize(double value) {
    final next = scale.clamp(value);
    if (next == _fontSize) return;
    _fontSize = next;
    notifyListeners();
    onChanged?.call(next);
  }

  void increase() => setFontSize(scale.increased(_fontSize));

  void decrease() => setFontSize(scale.decreased(_fontSize));

  void reset() => setFontSize(scale.defaultSize);
}
