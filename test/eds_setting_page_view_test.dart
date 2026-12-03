import 'package:easy_design_system/eds_setting_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('page renders a staged toggle and applies or reverts',
      (tester) async {
    final key = EdsSettingKey<bool>('enabled', defaultValue: false);
    final item = EdsSettingItem(
      id: 'enabled',
      title: 'Enabled',
      source: EdsStoredSetting(key),
      control: const EdsSettingToggle(),
    );
    final store = EdsInMemoryStore();
    final session = EdsSettingSession(
      store: store,
      page: EdsSettingPage(
        id: 'page',
        commit: EdsCommitPolicy.stagedPage,
        sections: [
          EdsSettingSection(id: 'general', items: [item]),
        ],
      ),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: EdsSettingPageView(session: session),
          ),
        ),
      ),
    );
    session.setValue(item, true);
    await tester.pumpAndSettle();
    expect(find.text('Unapplied'), findsOneWidget);
    expect(store.read(key).value, false);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(store.read(key).value, true);
    session.setValue(item, false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Revert'));
    await tester.pumpAndSettle();
    expect(session.value(item), true);
    expect(session.isDirty, isFalse);
  });

  testWidgets('renderer reports validation errors without losing drafts',
      (tester) async {
    final key = EdsSettingKey<String>('name', defaultValue: 'Old');
    final item = EdsSettingItem(
      id: 'name',
      title: 'Name',
      source: EdsStoredSetting(key),
      control: const EdsSettingTextField(),
      validator: (draft) => [
        if (draft.value(key).isEmpty) const EdsSettingIssue('Name required'),
      ],
    );
    final store = EdsInMemoryStore();
    final session = EdsSettingSession(
      store: store,
      page: EdsSettingPage(
        id: 'page',
        sections: [
          EdsSettingSection(
            id: 'general',
            commit: EdsCommitPolicy.stagedSection,
            items: [item],
          ),
        ],
      ),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: EdsSettingPageView(session: session),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.text('Name required'), findsOneWidget);
    expect(session.isDirty, isTrue);
    expect(store.read(key).value, 'Old');
    await tester.tap(find.text('Revert'));
    await tester.pumpAndSettle();
    expect(find.text('Old'), findsOneWidget);
    expect(session.isDirty, isFalse);
  });
}
