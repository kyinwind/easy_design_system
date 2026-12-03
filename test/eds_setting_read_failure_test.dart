import 'package:easy_design_system/eds_setting_kit.dart';
import 'package:flutter_test/flutter_test.dart';

class _ReadFailureStore extends EdsInMemoryStore {
  _ReadFailureStore(this.bad);

  final EdsSettingAddress bad;
  bool fails = true;

  @override
  Object? readRaw(EdsSettingAddress address) {
    if (fails && address == bad) throw StateError('Unavailable');
    return super.readRaw(address);
  }
}

void main() {
  final bad = EdsSettingKey<bool>('bad', defaultValue: false);
  final good = EdsSettingKey<int>('good', defaultValue: 13);
  final page = EdsSettingPage(
    id: 'page',
    sections: [
      EdsSettingSection(
        id: 'general',
        items: [
          EdsSettingItem(
            id: 'bad',
            title: 'Bad',
            source: EdsStoredSetting(bad),
          ),
          EdsSettingItem(
            id: 'good',
            title: 'Good',
            source: EdsStoredSetting(good),
          ),
        ],
      ),
    ],
  );

  test('sync isolates unreadable row and blocks unsafe commit', () {
    final store = _ReadFailureStore(bad.address);
    final session = EdsSettingSession(page: page, store: store);
    addTearDown(session.dispose);
    expect(session.unreadableItemIds, {'bad'});
    expect(session.valueFor('good'), 13);
    expect(() => session.valueFor('bad'), throwsStateError);
    expect(session.isEnabled('bad'), isFalse);
    expect(() => session.setValueFor('good', 20), throwsStateError);
    store.fails = false;
    session.reload();
    expect(session.unreadableItemIds, isEmpty);
    session.setValueFor('good', 20);
    expect(store.read(good).value, 20);
  });

  test('async reload isolates failure and recovers on retry', () async {
    final store = _ReadFailureStore(bad.address);
    final session = EdsSettingAsyncSession(
      page: page,
      store: EdsAsyncStoreAdapter(store),
    );
    addTearDown(session.dispose);
    await session.reload();
    expect(session.isLoaded, isTrue);
    expect(session.unreadableItemIds, {'bad'});
    expect(session.valueFor('good'), 13);
    await expectLater(session.setValueFor('good', 20), throwsStateError);
    store.fails = false;
    await session.reload();
    expect(session.unreadableItemIds, isEmpty);
    await session.setValueFor('good', 20);
    expect(store.read(good).value, 20);
  });
}
