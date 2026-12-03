import 'package:flutter/widgets.dart';

import 'eds_value_picker.dart';
import 'eds_value_picker_style.dart';

enum EdsDurationUnit {
  milliseconds('ms'),
  seconds('s'),
  minutes('min');

  const EdsDurationUnit(this.symbol);

  final String symbol;
}

/// The supplied value, bounds and step are all expressed in [unit].
class EdsDurationPicker extends StatelessWidget {
  const EdsDurationPicker({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.onChanged,
    this.unit = EdsDurationUnit.milliseconds,
    this.precision,
    this.presets = const [],
    this.style = EdsValuePickerStyle.compact,
    this.rulerConfiguration = EdsRulerConfiguration.standard,
  });

  final double value;
  final double min;
  final double max;
  final double step;
  final ValueChanged<double>? onChanged;
  final EdsDurationUnit unit;
  final int? precision;
  final List<double> presets;
  final EdsValuePickerStyle style;
  final EdsRulerConfiguration rulerConfiguration;

  @override
  Widget build(BuildContext context) => EdsValuePicker(
        value: value,
        min: min,
        max: max,
        step: step,
        onChanged: onChanged,
        suffix: unit.symbol,
        precision: precision,
        presets: presets,
        style: style,
        rulerConfiguration: rulerConfiguration,
      );
}
