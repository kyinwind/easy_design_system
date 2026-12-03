import 'package:easy_design_system/eds_setting_kit.dart';
import 'package:flutter_test/flutter_test.dart';

class _FailingStore extends EdsSettingStore {
  final memory = EdsInMemoryStore();
  EdsSettingAddress? failing;
  EdsSettingAddress? rollbackFailing;

  @override
  Object? readRaw(EdsSettingAddress address) => memory.readRaw(address);

  @override
  void writeRaw(EdsSettingAddress address, Object value) {
    if (address == failing) throw StateError('write failed');
    memory.writeRaw(address, value);
  }

  @override
  void remove(EdsSettingAddress address) {
    if (address == rollbackFailing) throw StateError('rollback failed');
    memory.remove(address);
  }
}

void main() {
  late EdsSettingKey<bool> enabled;
  late EdsSettingKey<int> size;
  late EdsSettingKey<String> name;
  late EdsSettingItem<bool> toggle;
  late EdsSettingItem<int> font;
  late EdsSettingItem<String> title;
  late EdsSettingPage page;
  const target = EdsCommitTarget.section('editor');

  setUp(() {
    enabled = EdsSettingKey('enabled', defaultValue: false);
    size = EdsSettingKey('size', defaultValue: 13);
    name = EdsSettingKey('name', defaultValue: 'Default');
    toggle = EdsSettingItem(
      id: 'toggle',
      title: 'Enabled',
      source: EdsStoredSetting(enabled),
    );
    font = EdsSettingItem(
      id: 'font',
      title: 'Font size',
      source: EdsStoredSetting(size),
    );
    title = EdsSettingItem(
      id: 'title',
      title: 'Title',
      source: EdsStoredSetting(name),
    );
    page = EdsSettingPage(
      id: 'settings',
      sections: [
        EdsSettingSection(id: 'general', items: [toggle]),
        EdsSettingSection(
          id: 'editor',
          items: [font, title],
          commit: EdsCommitPolicy.stagedSection,
          validator: (draft) => [
            if (draft.value(size) < 10) const EdsSettingIssue('Font too small'),
          ],
        ),
      ],
    );
  });

  test('immediate writes, drafts and one successful commit notification', () {
    final store = EdsInMemoryStore();
    final commits = <EdsSettingChangeSet>[];
    final session = EdsSettingSession(
      page: page,
      store: store,
      onCommitted: commits.add,
    );
    addTearDown(session.dispose);
    var notices = 0;
    session.addListener(() => notices++);
    expect(session.value(font), 13);
    session.setValue(toggle, true);
    expect(store.read(enabled).value, true);
    session.setValue(font, 18);
    session.setValue(title, 'New');
    expect(session.value(font), 18);
    expect(store.read(size).value, 13);
    final before = notices;
    final result = session.apply(target);
    expect(notices, before + 1);
    expect(result.changes.length, 2);
    expect(commits.length, 2);
    expect(store.read(size).value, 18);
    expect(session.isDirty, isFalse);
  });

  test('validation leaves drafts intact and revert differs from reset', () {
    final store = EdsInMemoryStore({size.address: 20});
    final session = EdsSettingSession(page: page, store: store);
    addTearDown(session.dispose);
    session.setValue(font, 5);
    expect(() => session.apply(target),
        throwsA(isA<EdsSettingValidationFailure>()));
    expect(store.read(size).value, 20);
    expect(session.value(font), 5);
    session.revert(target);
    expect(session.value(font), 20);
    session.reset('font');
    expect(session.value(font), 13);
    expect(store.read(size).value, 20);
    session.apply(target);
    expect(store.readRaw(size.address), isNull);
  });

  test('external changes conflict until explicitly resolved', () {
    final store = EdsInMemoryStore();
    final session = EdsSettingSession(page: page, store: store);
    addTearDown(session.dispose);
    session.setValue(font, 18);
    store.writeRaw(size.address, 22);
    expect(() => session.apply(target), throwsA(isA<EdsSettingConflict>()));
    expect(session.value(font), 18);
    session.resolveConflict('font', EdsSettingConflictResolution.keepDraft);
    session.apply(target);
    expect(store.read(size).value, 18);
  });

  test('sequential backend compensates earlier successful writes', () {
    final store = _FailingStore()..failing = name.address;
    final session = EdsSettingSession(page: page, store: store);
    addTearDown(session.dispose);
    session.setValue(font, 18);
    session.setValue(title, 'New');
    expect(() => session.apply(target), throwsA(isA<EdsSettingApplyFailure>()));
    expect(store.readRaw(size.address), isNull);
    expect(session.isDirty, isTrue);
    expect(session.needsReconciliation, isFalse);
  });

  test('rollback failure blocks further mutations until reload', () {
    final store = _FailingStore()
      ..failing = name.address
      ..rollbackFailing = size.address;
    final session = EdsSettingSession(page: page, store: store);
    addTearDown(session.dispose);
    session.setValue(font, 18);
    session.setValue(title, 'New');
    expect(() => session.apply(target), throwsA(isA<EdsSettingApplyFailure>()));
    expect(session.needsReconciliation, isTrue);
    expect(() => session.setValue(toggle, true), throwsStateError);
    expect(() => session.reload(), throwsStateError);
    session.reload(discardDrafts: true);
    expect(session.needsReconciliation, isFalse);
    expect(session.value(font), 18);
  });

  test('duplicate addresses and staged computed sources are rejected', () {
    expect(
      () => EdsSettingPage(
        id: 'bad',
        sections: [
          EdsSettingSection(id: 's', items: [font, font])
        ],
      ),
      throwsArgumentError,
    );
    final computed = EdsSettingItem(
      id: 'system',
      title: 'System',
      source: EdsComputedSetting<bool>(
        id: 'system',
        read: () => true,
        write: (_) {},
      ),
    );
    expect(
      () => EdsSettingPage(
        id: 'bad',
        commit: EdsCommitPolicy.stagedPage,
        sections: [
          EdsSettingSection(id: 's', items: [computed])
        ],
      ),
      throwsArgumentError,
    );
  });

  test('stored value origin distinguishes absence and type repair', () {
    final store = EdsInMemoryStore();
    expect(store.read(size).origin, EdsSettingValueOrigin.defaulted);
    store.writeRaw(size.address, 13.0);
    expect(store.read(size).value, 13);
    expect(store.read(size).origin, EdsSettingValueOrigin.repaired);
    store.writeRaw(size.address, 13);
    expect(store.read(size).origin, EdsSettingValueOrigin.stored);
  });
}
