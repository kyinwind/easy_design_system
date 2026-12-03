import 'dart:async';

import 'package:easy_design_system/eds_setting_kit.dart';
import 'package:flutter_test/flutter_test.dart';

class _GateStore extends EdsSettingAsyncStore {
  final memory = EdsInMemoryStore();
  final started = Completer<void>();
  final gate = Completer<void>();
  bool fail = false;

  @override
  Future<Object?> readRaw(EdsSettingAddress address) async =>
      memory.readRaw(address);

  @override
  Future<void> writeRaw(EdsSettingAddress address, Object value) async {
    if (!started.isCompleted) started.complete();
    await gate.future;
    if (fail) throw StateError('Write failed');
    memory.writeRaw(address, value);
  }

  @override
  Future<void> remove(EdsSettingAddress address) async {
    memory.remove(address);
  }
}

void main() {
  final key = EdsSettingKey<int>('size', defaultValue: 13);
  final item = EdsSettingItem(
    id: 'size',
    title: 'Size',
    source: EdsStoredSetting(key),
  );
  EdsSettingPage page(EdsCommitPolicy policy) => EdsSettingPage(
        id: 'page',
        commit: policy,
        sections: [
          EdsSettingSection(id: 'general', items: [item]),
        ],
      );

  test('optimistic immediate write rolls back on failure', () async {
    final store = _GateStore()..fail = true;
    final session = EdsSettingAsyncSession(
      page: page(EdsCommitPolicy.immediate),
      store: store,
    );
    addTearDown(session.dispose);
    await session.reload();
    final pending = session.setValueFor('size', 20);
    final failure = expectLater(
      pending,
      throwsA(isA<EdsAsyncTransactionFailure>()),
    );
    await store.started.future;
    expect(session.valueFor('size'), 20);
    expect(session.isBusy, isTrue);
    await expectLater(session.setValueFor('size', 25), throwsStateError);
    store.gate.complete();
    await failure;
    expect(session.valueFor('size'), 13);
    expect(session.isBusy, isFalse);
  });

  test('staged commit retains drafts until persistence succeeds', () async {
    final store = _GateStore();
    final commits = <EdsSettingChangeSet>[];
    final session = EdsSettingAsyncSession(
      page: page(EdsCommitPolicy.stagedPage),
      store: store,
      onCommitted: commits.add,
    );
    addTearDown(session.dispose);
    await session.reload();
    await session.setValueFor('size', 18);
    expect(store.memory.read(key).value, 13);
    final pending = session.apply(const EdsCommitTarget.page());
    await store.started.future;
    expect(session.isDirty, isTrue);
    expect(commits, isEmpty);
    store.gate.complete();
    await pending;
    expect(store.memory.read(key).value, 18);
    expect(session.isDirty, isFalse);
    expect(commits.length, 1);
  });

  test('stale async baseline preserves draft for explicit resolution',
      () async {
    final store = EdsInMemoryStore();
    final session = EdsSettingAsyncSession(
      page: page(EdsCommitPolicy.stagedPage),
      store: EdsAsyncStoreAdapter(store),
    );
    addTearDown(session.dispose);
    await session.reload();
    await session.setValueFor('size', 18);
    store.writeRaw(key.address, 22);
    await expectLater(
      session.apply(const EdsCommitTarget.page()),
      throwsA(isA<EdsAsyncTransactionConflict>()),
    );
    expect(session.valueFor('size'), 18);
    await session.resolveConflict(
      'size',
      EdsSettingConflictResolution.keepDraft,
    );
    await session.apply(const EdsCommitTarget.page());
    expect(store.read(key).value, 18);
  });
}
