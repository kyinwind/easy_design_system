import '../store/eds_setting_store.dart';
import 'eds_setting_value.dart';

/// A typed binding to persistent storage or a host-owned system value.
abstract class EdsSettingSource<T extends Object> {
  EdsSettingAddress get address;

  T? get defaultValue;

  bool accepts(Object value);

  Object? readRaw(EdsSettingStore store);

  EdsSettingRead<T> decode(Object? raw);

  void writeRaw(EdsSettingStore store, Object? value);
}

class EdsStoredSetting<T extends Object> extends EdsSettingSource<T> {
  EdsStoredSetting(this.key);

  final EdsSettingKey<T> key;

  @override
  EdsSettingAddress get address => key.address;

  @override
  T get defaultValue => key.defaultValue;

  @override
  bool accepts(Object value) => key.accepts(value);

  @override
  Object? readRaw(EdsSettingStore store) => store.readRaw(address);

  @override
  EdsSettingRead<T> decode(Object? raw) => key.decode(raw);

  @override
  void writeRaw(EdsSettingStore store, Object? value) {
    if (value == null) {
      store.remove(address);
    } else {
      if (!accepts(value)) throw ArgumentError('Invalid setting value');
      store.writeRaw(address, value);
    }
  }
}

/// Computed sources are immediate only; host writes must be failure-atomic.
class EdsComputedSetting<T extends Object> extends EdsSettingSource<T> {
  EdsComputedSetting({
    required String id,
    required this.read,
    required this.write,
    this.defaultValue,
  }) : address = EdsSettingAddress.computed(id) {
    if (id.trim().isEmpty || ![bool, int, double, String].contains(T)) {
      throw ArgumentError('Invalid computed source');
    }
    if (defaultValue != null && !accepts(defaultValue!)) {
      throw ArgumentError('Invalid computed default');
    }
  }

  @override
  final EdsSettingAddress address;
  final T Function() read;
  final void Function(T) write;

  @override
  final T? defaultValue;

  @override
  bool accepts(Object value) =>
      value is T && edsValidSettingValue(value);

  @override
  Object readRaw(EdsSettingStore store) => read();

  @override
  EdsSettingRead<T> decode(Object? raw) {
    if (raw != null && accepts(raw)) {
      return EdsSettingRead(raw as T, EdsSettingValueOrigin.stored);
    }
    throw StateError('Invalid computed value at $address');
  }

  @override
  void writeRaw(EdsSettingStore store, Object? value) {
    if (value == null || !accepts(value)) {
      throw ArgumentError('Invalid computed value');
    }
    write(value as T);
  }
}
