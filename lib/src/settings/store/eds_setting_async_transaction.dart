import '../model/eds_setting_value.dart';
import 'eds_setting_async_store.dart';
import 'eds_setting_store.dart';

class EdsAsyncTransactionConflict implements Exception {
  const EdsAsyncTransactionConflict(this.address);

  final EdsSettingAddress address;
}

class EdsAsyncTransactionFailure implements Exception {
  EdsAsyncTransactionFailure(
      this.cause, List<EdsSettingAddress> rollbackFailures)
      : rollbackFailures = List.unmodifiable(rollbackFailures);

  final Object cause;
  final List<EdsSettingAddress> rollbackFailures;
}

/// Serializes writes issued through this coordinator only. It cannot prevent
/// external processes or other coordinators from modifying the backend.
class EdsSettingAsyncTransaction {
  EdsSettingAsyncTransaction(this.store);

  final EdsSettingAsyncStore store;
  Future<void> _tail = Future<void>.value();
  bool _needsReconciliation = false;

  bool get needsReconciliation => _needsReconciliation;

  Future<void> commit(
    List<EdsSettingWrite> changes, {
    required Map<EdsSettingAddress, Object?> expected,
  }) {
    final writes = List<EdsSettingWrite>.of(changes);
    final baselines = Map<EdsSettingAddress, Object?>.of(expected);
    final result = _tail.then((_) => _commit(writes, baselines));
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<void> _commit(
    List<EdsSettingWrite> changes,
    Map<EdsSettingAddress, Object?> expected,
  ) async {
    if (_needsReconciliation) {
      throw StateError('Reconciliation required');
    }
    final seen = <EdsSettingAddress>{};
    for (final change in changes) {
      if (change.address.isComputed ||
          !seen.add(change.address) ||
          !expected.containsKey(change.address)) {
        throw ArgumentError('Invalid transaction address');
      }
      final value = change.value;
      if (value != null && !edsValidSettingValue(value)) {
        throw ArgumentError('Invalid transaction value');
      }
    }
    for (final change in changes) {
      final current = await store.readRaw(change.address);
      if (!edsSameSettingValue(current, expected[change.address])) {
        throw EdsAsyncTransactionConflict(change.address);
      }
    }
    if (store.supportsAtomicBatch) {
      try {
        await store.commitBatch(changes);
      } catch (error) {
        throw EdsAsyncTransactionFailure(error, const []);
      }
      return;
    }
    final written = <EdsSettingWrite>[];
    try {
      for (final change in changes) {
        await _write(change);
        written.add(change);
      }
    } catch (error) {
      final failed = <EdsSettingAddress>[];
      for (final change in written.reversed) {
        try {
          await _write(
              EdsSettingWrite(change.address, expected[change.address]));
        } catch (_) {
          failed.add(change.address);
        }
      }
      _needsReconciliation = failed.isNotEmpty;
      throw EdsAsyncTransactionFailure(error, failed);
    }
  }

  Future<void> _write(EdsSettingWrite change) async {
    final value = change.value;
    if (value == null) {
      await store.remove(change.address);
    } else {
      await store.writeRaw(change.address, value);
    }
  }
}
