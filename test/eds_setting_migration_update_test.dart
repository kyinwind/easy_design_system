import 'package:easy_design_system/eds_setting_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('migration chains update data and schema together', () async {
    const old = EdsSettingAddress('old');
    const renamed = EdsSettingAddress('renamed');
    const version = EdsSettingAddress('schema');
    final store = EdsInMemoryStore({old: 10});
    final runner = EdsSettingMigrationRunner(
      store: EdsAsyncStoreAdapter(store),
      versionAddress: version,
      targetVersion: 3,
      migrations: [
        EdsSettingMigration(
          fromVersion: 1,
          addresses: {old, renamed},
          transform: (v) {
            v.write(renamed, v.read(old));
            v.write(old, null);
          },
        ),
        EdsSettingMigration(
          fromVersion: 2,
          addresses: {renamed},
          transform: (v) => v.write(renamed, (v.read(renamed) as int) * 2),
        ),
      ],
    );
    expect(await runner.run(), 3);
    expect(store.readRaw(version), 3);
    expect(store.readRaw(old), isNull);
    expect(store.readRaw(renamed), 20);
    expect(await runner.run(), 3);
    expect(store.readRaw(renamed), 20);
  });

  test('failed migration leaves original data and marker intact', () async {
    const key = EdsSettingAddress('key');
    const version = EdsSettingAddress('schema');
    final store = EdsInMemoryStore({key: 10});
    final runner = EdsSettingMigrationRunner(
      store: EdsAsyncStoreAdapter(store),
      versionAddress: version,
      targetVersion: 2,
      migrations: [
        EdsSettingMigration(
          fromVersion: 1,
          addresses: {key},
          transform: (v) {
            v.write(key, 20);
            throw StateError('migration failed');
          },
        ),
      ],
    );
    await expectLater(runner.run(), throwsStateError);
    expect(store.readRaw(key), 10);
    expect(store.readRaw(version), isNull);
  });

  final key = EdsSettingKey<int>('size', defaultValue: 13);
  EdsSettingPage page(String title, {bool empty = false}) => EdsSettingPage(
        id: 'page',
        commit: EdsCommitPolicy.stagedPage,
        sections: [
          EdsSettingSection(
            id: 'editor',
            items: [
              if (!empty)
                EdsSettingItem(
                  id: 'size',
                  title: title,
                  source: EdsStoredSetting(key),
                ),
            ],
          ),
        ],
      );

  test('display-only update preserves draft and rejects dirty removal', () {
    final store = EdsInMemoryStore();
    final session = EdsSettingSession(page: page('Old'), store: store);
    addTearDown(session.dispose);
    session.setValueFor('size', 18);
    session.updatePage(page('New'));
    expect(session.page.allItems.single.title, 'New');
    expect(session.valueFor('size'), 18);
    expect(session.isDirty, isTrue);
    expect(
      () => session.updatePage(
        page('New', empty: true),
        policy: EdsSettingPageUpdatePolicy.structural,
      ),
      throwsStateError,
    );
    session.apply(const EdsCommitTarget.page());
    expect(store.read(key).value, 18);
  });

  test('async declaration replacement preserves existing draft', () async {
    final store = EdsInMemoryStore();
    final session = EdsSettingAsyncSession(
      page: page('Old'),
      store: EdsAsyncStoreAdapter(store),
    );
    addTearDown(session.dispose);
    await session.reload();
    await session.setValueFor('size', 19);
    await session.updatePage(page('New'));
    expect(session.page.allItems.single.title, 'New');
    expect(session.valueFor('size'), 19);
    await session.apply(const EdsCommitTarget.page());
    expect(store.read(key).value, 19);
  });
}
