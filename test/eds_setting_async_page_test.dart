import 'package:easy_design_system/eds_setting_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final key = EdsSettingKey<bool>('flag', defaultValue: false);
  final item = EdsSettingItem(
    id: 'flag',
    title: 'Flag',
    source: EdsStoredSetting(key),
    control: const EdsSettingToggle(),
  );
  EdsSettingPage page(EdsCommitPolicy commit) => EdsSettingPage(
        id: 'page',
        commit: commit,
        sections: [
          EdsSettingSection(id: 'general', items: [item]),
        ],
      );

  testWidgets('shared page loads and applies async changes', (tester) async {
    final store = EdsInMemoryStore();
    final session = EdsSettingAsyncSession(
      page: page(EdsCommitPolicy.stagedPage),
      store: EdsAsyncStoreAdapter(store),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: EdsSettingPageView(session: session),
        ),
      ),
    ));
    expect(find.text('Load settings'), findsOneWidget);
    await tester.tap(find.text('Load settings'));
    await tester.pumpAndSettle();
    expect(session.isLoaded, isTrue);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(session.isDirty, isTrue);
    expect(store.read(key).value, isFalse);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(store.read(key).value, isTrue);
    expect(session.isDirty, isFalse);
  });

  test('leave decision preserves or discards drafts explicitly', () async {
    final session = EdsSettingSession(
      page: page(EdsCommitPolicy.stagedPage),
      store: EdsInMemoryStore(),
    );
    addTearDown(session.dispose);
    session.setValue(item, true);
    expect(await edsCanLeaveSettings(session, EdsSettingLeaveDecision.stay),
        isFalse);
    expect(
      await edsCanLeaveSettings(session, EdsSettingLeaveDecision.keepDrafts),
      isTrue,
    );
    expect(session.isDirty, isTrue);
    expect(
      await edsCanLeaveSettings(session, EdsSettingLeaveDecision.discardDrafts),
      isTrue,
    );
    expect(session.isDirty, isFalse);
  });
}
