import '../model/eds_setting_value.dart';
import 'eds_setting_async_store.dart';
import 'eds_setting_async_transaction.dart';
import 'eds_setting_store.dart';

/// Pure transformation of a declared set of raw addresses.
/// Read/write access is limited to the migration's declared keys.
class EdsSettingMigration {
  EdsSettingMigration({
    required this.fromVersion,
    required Set<EdsSettingAddress> addresses,
    required this.transform,
  }) : addresses = Set.unmodifiable(addresses) {
    if (fromVersion < 1 || addresses.any((a) => a.isComputed)) {
      throw ArgumentError('Invalid migration declaration');
    }
  }

  final int fromVersion;
  int get toVersion => fromVersion + 1;
  final Set<EdsSettingAddress> addresses;
  final void Function(EdsSettingMigrationValues values) transform;
}

class EdsSettingMigrationValues {
  EdsSettingMigrationValues._(this._values, this._allowed);

  final Map<EdsSettingAddress, Object?> _values;
  final Set<EdsSettingAddress> _allowed;

  void _check(EdsSettingAddress address) {
    if (!_allowed.contains(address)) {
      throw ArgumentError('Undeclared migration address');
    }
  }

  Object? read(EdsSettingAddress address) {
    _check(address);
    return _values[address];
  }

  void write(EdsSettingAddress address, Object? value) {
    _check(address);
    if (value != null && !edsValidSettingValue(value)) {
      throw ArgumentError('Invalid migration value');
    }
    _values[address] = value;
  }
}

/// Run before constructing or reloading a session. The schema marker and
/// all data changes share one batch. Non-atomic stores are rejected to
/// avoid a partially migrated schema after process termination.
class EdsSettingMigrationRunner {
  EdsSettingMigrationRunner({
    required this.store,
    required this.versionAddress,
    required this.targetVersion,
    required List<EdsSettingMigration> migrations,
    this.initialVersion = 1,
  }) : migrations = List.unmodifiable(migrations) {
    if (versionAddress.isComputed ||
        initialVersion < 1 ||
        targetVersion < initialVersion) {
      throw ArgumentError('Invalid migration configuration');
    }
    final versions = <int>{};
    for (final migration in migrations) {
      if (!versions.add(migration.fromVersion) ||
          migration.addresses.contains(versionAddress)) {
        throw ArgumentError('Invalid migration chain');
      }
    }
  }

  final EdsSettingAsyncStore store;
  final EdsSettingAddress versionAddress;
  final int targetVersion;
  final int initialVersion;
  final List<EdsSettingMigration> migrations;
  bool _running = false;

  Future<int> run() async {
    if (_running) throw StateError('Migration already running');
    _running = true;
    try {
      final marker = await store.readRaw(versionAddress);
      final version = marker ?? initialVersion;
      if (version is! int || version < initialVersion) {
        throw StateError('Invalid stored schema version');
      }
      if (version > targetVersion) {
        throw StateError('Schema downgrade is unsupported');
      }
      if (version == targetVersion) return version;
      if (!store.supportsAtomicBatch) {
        throw StateError('Migration requires atomic batch storage');
      }
      final chain = <EdsSettingMigration>[];
      for (var n = version; n < targetVersion; n++) {
        final matches = migrations.where((m) => m.fromVersion == n);
        if (matches.isEmpty) throw StateError('Missing migration from $n');
        chain.add(matches.single);
      }
      final addresses = {
        for (final migration in chain) ...migration.addresses,
      };
      final before = <EdsSettingAddress, Object?>{
        versionAddress: marker,
      };
      for (final address in addresses) {
        before[address] = await store.readRaw(address);
      }
      final after = Map<EdsSettingAddress, Object?>.of(before);
      for (final migration in chain) {
        migration.transform(
          EdsSettingMigrationValues._(after, migration.addresses),
        );
      }
      after[versionAddress] = targetVersion;
      await EdsSettingAsyncTransaction(store).commit(
        [
          for (final entry in after.entries)
            EdsSettingWrite(entry.key, entry.value),
        ],
        expected: before,
      );
      return targetVersion;
    } finally {
      _running = false;
    }
  }
}
