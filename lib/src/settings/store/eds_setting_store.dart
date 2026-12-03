import '../model/eds_setting_value.dart';

/// Null denotes removal, not a persisted value.
class EdsSettingWrite {
  const EdsSettingWrite(this.address, this.value);

  final EdsSettingAddress address;
  final Object? value;
}

/// Synchronous backend. A failed individual write must not mutate its key.
/// Batch atomicity is opt-in; ordinary backends are compensated by the session.
abstract class EdsSettingStore {
  bool get supportsAtomicBatch => false;

  Object? readRaw(EdsSettingAddress address);

  void writeRaw(EdsSettingAddress address, Object value);

  void remove(EdsSettingAddress address);

  void commitBatch(List<EdsSettingWrite> changes) {
    for (final change in changes) {
      final value = change.value;
      if (value == null) {
        remove(change.address);
      } else {
        writeRaw(change.address, value);
      }
    }
  }

  EdsSettingRead<T> read<T extends Object>(EdsSettingKey<T> key) =>
      key.decode(readRaw(key.address));
}

/// In-memory backend for previews and tests, not durable persistence.
class EdsInMemoryStore extends EdsSettingStore {
  EdsInMemoryStore([Map<EdsSettingAddress, Object> initial = const {}])
      : _values = Map.of(initial);

  final Map<EdsSettingAddress, Object> _values;

  Map<EdsSettingAddress, Object> get snapshot => Map.unmodifiable(_values);

  @override
  bool get supportsAtomicBatch => true;

  @override
  Object? readRaw(EdsSettingAddress address) => _values[address];

  @override
  void writeRaw(EdsSettingAddress address, Object value) {
    if (!edsValidSettingValue(value)) {
      throw ArgumentError('Unsupported setting value');
    }
    _values[address] = value;
  }

  @override
  void remove(EdsSettingAddress address) => _values.remove(address);

  @override
  void commitBatch(List<EdsSettingWrite> changes) {
    final next = Map<EdsSettingAddress, Object>.of(_values);
    for (final change in changes) {
      final value = change.value;
      if (value == null) {
        next.remove(change.address);
      } else {
        if (!edsValidSettingValue(value)) {
          throw ArgumentError('Unsupported setting value');
        }
        next[change.address] = value;
      }
    }
    _values
      ..clear()
      ..addAll(next);
  }
}
