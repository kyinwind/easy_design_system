import 'dart:math' as math;

class EdsValueTick {
  const EdsValueTick(this.value, {required this.major});

  final double value;
  final bool major;
}

/// Pure numeric model; the upper bound can be off the step grid.
class EdsValueScale {
  const EdsValueScale({
    required this.min,
    required this.max,
    required this.step,
  });

  final double min;
  final double max;
  final double step;

  bool get isValid =>
      min.isFinite &&
      max.isFinite &&
      max >= min &&
      step.isFinite &&
      step > 0 &&
      ((max - min) / step).isFinite;

  double normalized(double value) {
    if (!isValid) return 0;
    if (!value.isFinite) return min;
    final clamped = value.clamp(min, max).toDouble();
    if (clamped == max) return max;
    final index = ((clamped - min) / step).roundToDouble();
    final grid = (min + index * step).clamp(min, max).toDouble();
    return (max - clamped).abs() < (grid - clamped).abs() ? max : grid;
  }

  double advanced(double value, int count) {
    if (!isValid) return 0;
    final current = normalized(value);
    if (count == 0) return current;
    if (count < 0 && current == max) {
      final index = (max - min) / step;
      final last = index.floorToDouble();
      if (index - last > 1e-9) {
        return normalized(min + (last + count + 1) * step);
      }
    }
    final target = current + count * step;
    if (!target.isFinite) return count > 0 ? max : min;
    return normalized(target);
  }

  double fraction(double value) {
    if (!isValid || min == max) return 0;
    return (normalized(value) - min) / (max - min);
  }

  int get precision {
    if (!isValid) return 0;
    for (var i = 0; i <= 12; i++) {
      final factor = math.pow(10, i);
      if ([min, max, step].every((value) {
        final scaled = value * factor;
        return scaled.isFinite &&
            (scaled - scaled.roundToDouble()).abs() < 1e-7;
      })) {
        return i;
      }
    }
    return 12;
  }

  List<EdsValueTick> visibleTicks(
    double value, {
    required int radius,
    int majorInterval = 5,
  }) {
    if (!isValid) return const [];
    final current = normalized(value);
    final center = ((current - min) / step).roundToDouble();
    final count = radius.clamp(0, 250);
    final interval = math.max(1, majorInterval);
    final ticks = <EdsValueTick>[];
    for (var offset = -count; offset <= count; offset++) {
      final index = center + offset;
      final tick = min + index * step;
      if (index < 0 || tick > max + step * 1e-8) continue;
      final bounded = math.min(max, tick);
      if (ticks.isNotEmpty && ticks.last.value == bounded) continue;
      ticks.add(EdsValueTick(
        bounded,
        major: index % interval == 0 || bounded == max,
      ));
    }
    if ((max - current).abs() / step <= count + 1 &&
        !ticks.any((tick) => (tick.value - max).abs() < step * 1e-8)) {
      ticks.add(EdsValueTick(max, major: true));
    }
    return ticks;
  }
}
