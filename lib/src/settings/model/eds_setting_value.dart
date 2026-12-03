/// Persistent address, independent of the UI item identifier.
class EdsSettingAddress {
  const EdsSettingAddress(this.name, {this.store = 'standard'});

  const EdsSettingAddress.computed(this.name) : store = null;

  final String name;
  final String? store;

  bool get isComputed => store == null;

  @override
  bool operator ==(Object other) =>
      other is EdsSettingAddress && other.name == name && other.store == store;

  @override
  int get hashCode => Object.hash(name, store);

  @override
  String toString() => '${store ?? 'computed'}/$name';
}

enum EdsSettingValueOrigin { stored, defaulted, repaired }

bool edsValidSettingValue(Object value) =>
    value is bool ||
    value is int ||
    value is String ||
    (value is double && value.isFinite);

bool edsSameSettingValue(Object? a, Object? b) =>
    a.runtimeType == b.runtimeType && a == b;

/// The type parameter must be bool, int, double or String.
class EdsSettingKey<T extends Object> {
  EdsSettingKey(
    String name, {
    required this.defaultValue,
    String store = 'standard',
  }) : address = EdsSettingAddress(name, store: store) {
    if (name.trim().isEmpty || store.trim().isEmpty) {
      throw ArgumentError('Setting address must not be empty');
    }
    if (!edsValidSettingValue(defaultValue) ||
        ![bool, int, double, String].contains(T)) {
      throw ArgumentError('Unsupported setting value type');
    }
  }

  final EdsSettingAddress address;
  final T defaultValue;

  bool accepts(Object value) =>
      value is T && edsValidSettingValue(value);

  EdsSettingRead<T> decode(Object? raw) {
    if (raw == null) {
      return EdsSettingRead(defaultValue, EdsSettingValueOrigin.defaulted);
    }
    if (accepts(raw)) {
      return EdsSettingRead(raw as T, EdsSettingValueOrigin.stored);
    }
    Object? converted;
    if (T == double && raw is int) {
      final value = raw.toDouble();
      if (value.toInt() == raw) converted = value;
    } else if (T == int && raw is double && raw.isFinite) {
      if (raw.abs() < 9007199254740992 && raw.truncateToDouble() == raw) {
        converted = raw.toInt();
      }
    }
    return EdsSettingRead(
      converted is T ? converted : defaultValue,
      EdsSettingValueOrigin.repaired,
    );
  }
}

class EdsSettingRead<T extends Object> {
  const EdsSettingRead(this.value, this.origin);

  final T value;
  final EdsSettingValueOrigin origin;
}
