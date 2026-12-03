import 'eds_setting_value.dart';

typedef EdsConditionLookup = Object? Function(EdsSettingAddress address);

/// Typed, composable conditions. No expression parser or visibility recursion.
sealed class EdsSettingCondition {
  const EdsSettingCondition();

  static EdsSettingCondition equals<T extends Object>(
    EdsSettingKey<T> key,
    T value,
  ) {
    if (!key.accepts(value)) throw ArgumentError('Invalid condition value');
    return _Equals(key.address, value);
  }

  factory EdsSettingCondition.contains(
    EdsSettingKey<String> key,
    String token,
  ) = _Contains.fromKey;

  factory EdsSettingCondition.all(List<EdsSettingCondition> conditions) =>
      _Group(conditions, true);

  factory EdsSettingCondition.any(List<EdsSettingCondition> conditions) =>
      _Group(conditions, false);

  factory EdsSettingCondition.not(EdsSettingCondition condition) = _Not;

  Set<EdsSettingAddress> get references;

  bool isSatisfied(EdsConditionLookup lookup);
}

class _Equals extends EdsSettingCondition {
  const _Equals(this.address, this.expected);

  final EdsSettingAddress address;
  final Object expected;

  @override
  Set<EdsSettingAddress> get references => {address};

  @override
  bool isSatisfied(EdsConditionLookup lookup) =>
      lookup(address) == expected;
}

class _Contains extends EdsSettingCondition {
  _Contains.fromKey(EdsSettingKey<String> key, this.token)
      : address = key.address;

  final EdsSettingAddress address;
  final String token;

  @override
  Set<EdsSettingAddress> get references => {address};

  @override
  bool isSatisfied(EdsConditionLookup lookup) {
    final value = lookup(address);
    return value is String &&
        value.split(',').map((part) => part.trim()).contains(token);
  }
}

class _Group extends EdsSettingCondition {
  _Group(List<EdsSettingCondition> conditions, this.requireAll)
      : conditions = List.unmodifiable(conditions);

  final List<EdsSettingCondition> conditions;
  final bool requireAll;

  @override
  Set<EdsSettingAddress> get references => {
        for (final condition in conditions) ...condition.references,
      };

  @override
  bool isSatisfied(EdsConditionLookup lookup) {
    return requireAll
        ? conditions.every((condition) => condition.isSatisfied(lookup))
        : conditions.any((condition) => condition.isSatisfied(lookup));
  }
}

class _Not extends EdsSettingCondition {
  const _Not(this.condition);

  final EdsSettingCondition condition;

  @override
  Set<EdsSettingAddress> get references => condition.references;

  @override
  bool isSatisfied(EdsConditionLookup lookup) =>
      !condition.isSatisfied(lookup);
}

enum EdsSettingConditionEffect { hidden, shown, disabled, enabled }

class EdsSettingVisibility {
  const EdsSettingVisibility(this.condition, this.effect);

  const EdsSettingVisibility.hiddenWhen(this.condition)
      : effect = EdsSettingConditionEffect.hidden;

  const EdsSettingVisibility.shownWhen(this.condition)
      : effect = EdsSettingConditionEffect.shown;

  const EdsSettingVisibility.disabledWhen(this.condition)
      : effect = EdsSettingConditionEffect.disabled;

  const EdsSettingVisibility.enabledWhen(this.condition)
      : effect = EdsSettingConditionEffect.enabled;

  final EdsSettingCondition condition;
  final EdsSettingConditionEffect effect;

  bool visible(EdsConditionLookup lookup) => switch (effect) {
        EdsSettingConditionEffect.hidden => !condition.isSatisfied(lookup),
        EdsSettingConditionEffect.shown => condition.isSatisfied(lookup),
        _ => true,
      };

  bool enabled(EdsConditionLookup lookup) => switch (effect) {
        EdsSettingConditionEffect.disabled => !condition.isSatisfied(lookup),
        EdsSettingConditionEffect.enabled => condition.isSatisfied(lookup),
        _ => true,
      };
}
