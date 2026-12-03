import '../model/eds_setting_value.dart';
import 'eds_setting_store.dart';

/// Async persistence contract. Failed writes must not change the address.
/// An atomic batch must either apply every change or leave storage unchanged.
abstract class EdsSettingAsyncStore {
  bool get supportsAtomicBatch => false;

  Future<Object?> readRaw(EdsSettingAddress address);

  Future<void> writeRaw(EdsSettingAddress address, Object value);

  Future<void> remove(EdsSettingAddress address);

  Future<void> commitBatch(List<EdsSettingWrite> changes) async {
    for (final change in changes) {
      final value = change.value;
      if (value == null) {
        await remove(change.address);
      } else {
        await writeRaw(change.address, value);
      }
    }
  }
}

/// Async adapter for an existing synchronous store, useful for tests.
/// This does not move blocking I/O to another isolate.
class EdsAsyncStoreAdapter extends EdsSettingAsyncStore {
  EdsAsyncStoreAdapter(this.store);

  final EdsSettingStore store;

  @override
  bool get supportsAtomicBatch => store.supportsAtomicBatch;

  @override
  Future<Object?> readRaw(EdsSettingAddress address) async =>
      store.readRaw(address);

  @override
  Future<void> writeRaw(EdsSettingAddress address, Object value) async =>
      store.writeRaw(address, value);

  @override
  Future<void> remove(EdsSettingAddress address) async =>
      store.remove(address);

  @override
  Future<void> commitBatch(List<EdsSettingWrite> changes) async =>
      store.commitBatch(changes);
}
