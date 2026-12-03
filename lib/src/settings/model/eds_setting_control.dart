import 'dart:math' as math;

import '../../components/input/eds_value_picker_style.dart';
import 'eds_setting_value.dart';

/// Presentation metadata, independent of persistence and session state.
sealed class EdsSettingControl<T extends Object> {
  const EdsSettingControl();

  bool acceptsType(Object? value);
}

class EdsSettingToggle extends EdsSettingControl<bool> {
  const EdsSettingToggle();

  @override
  bool acceptsType(Object? value) => value is bool;
}

class EdsSettingTextField extends EdsSettingControl<String> {
  const EdsSettingTextField({
    this.hint,
    this.obscureText = false,
  });

  final String? hint;
  final bool obscureText;

  @override
  bool acceptsType(Object? value) => value is String;
}

/// A numeric editor for int or double settings, preserving the source type.
class EdsSettingNumber<T extends num> extends EdsSettingControl<T> {
  EdsSettingNumber({
    required this.min,
    required this.max,
    required this.step,
    this.suffix = '',
    this.style = EdsValuePickerStyle.compact,
    this.rulerConfiguration = EdsRulerConfiguration.standard,
  }) {
    if (!min.isFinite ||
        !max.isFinite ||
        !step.isFinite ||
        max < min ||
        step <= 0 ||
        !((max - min) / step).isFinite ||
        ![int, double].contains(T)) {
      throw ArgumentError('Invalid numeric control range');
    }
    if (T == int && [min, max, step].any((n) => n != n.roundToDouble())) {
      throw ArgumentError('Integer controls require integral bounds and step');
    }
  }

  final double min;
  final double max;
  final double step;
  final String suffix;
  final EdsValuePickerStyle style;
  final EdsRulerConfiguration rulerConfiguration;

  @override
  bool acceptsType(Object? value) => value is T;

  T convert(double value) {
    if (!value.isFinite) throw ArgumentError('Invalid numeric value');
    final bounded = math.max(min, math.min(max, value));
    return (T == int ? bounded.round() : bounded.toDouble()) as T;
  }
}

class EdsSettingOption<T extends Object> {
  const EdsSettingOption(this.value, this.label);

  final T value;
  final String label;
}

class EdsSettingChoice<T extends Object> extends EdsSettingControl<T> {
  EdsSettingChoice(List<EdsSettingOption<T>> options)
      : options = List.unmodifiable(options) {
    final seen = <T>{};
    if (options.isEmpty ||
        options
            .any((o) => !edsValidSettingValue(o.value) || !seen.add(o.value))) {
      throw ArgumentError('Choice options must be nonempty and unique');
    }
  }

  final List<EdsSettingOption<T>> options;

  @override
  bool acceptsType(Object? value) => value is T;
}

/// Read-only display; the source can still be changed by host code.
class EdsSettingDisplay<T extends Object> extends EdsSettingControl<T> {
  const EdsSettingDisplay();

  @override
  bool acceptsType(Object? value) => value is T;
}

/// Host-defined presentation identified by a registry key.
class EdsSettingCustom<T extends Object> extends EdsSettingControl<T> {
  const EdsSettingCustom(this.registryId);

  final String registryId;

  @override
  bool acceptsType(Object? value) => value is T;
}
