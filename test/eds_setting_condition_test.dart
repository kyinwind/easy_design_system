import 'package:easy_design_system/eds_setting_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('conditions respect commit boundaries and preserve hidden drafts', () {
    final key = EdsSettingKey<bool>('flag', defaultValue: false);
    final flag = EdsSettingItem(
      id: 'flag',
      title: 'Flag',
      source: EdsStoredSetting(key),
    );
    final visibility = EdsSettingVisibility.shownWhen(
      EdsSettingCondition.equals(key, true),
    );
    final local = EdsSettingItem(
      id: 'local',
      title: 'Local name',
      source: EdsStoredSetting(
        EdsSettingKey<String>('local', defaultValue: ''),
      ),
      visibility: visibility,
    );
    final remote = EdsSettingItem(
      id: 'remote',
      title: 'Remote name',
      source: EdsStoredSetting(
        EdsSettingKey<String>('remote', defaultValue: ''),
      ),
      visibility: visibility,
    );
    final session = EdsSettingSession(
      store: EdsInMemoryStore(),
      page: EdsSettingPage(
        id: 'page',
        commit: EdsCommitPolicy.stagedSection,
        sections: [
          EdsSettingSection(id: 'a', items: [flag, local]),
          EdsSettingSection(id: 'b', items: [remote]),
        ],
      ),
    );
    addTearDown(session.dispose);
    expect(session.isVisible('local'), isFalse);
    expect(session.isVisible('remote'), isFalse);
    session.setValue(flag, true);
    expect(session.isVisible('local'), isTrue);
    expect(session.isVisible('remote'), isFalse);
    session.setValue(local, 'draft');
    session.setValue(flag, false);
    expect(session.isVisible('local'), isFalse);
    expect(session.value(local), 'draft');
    expect(() => session.setValue(local, 'blocked'), throwsStateError);
    expect(edsSearchSettingItems(session, 'name'), isEmpty);
    session.setValue(flag, true);
    session.apply(const EdsCommitTarget.section('a'));
    expect(session.isVisible('remote'), isTrue);
    expect(edsSearchSettingItems(session, 'remote name'), [remote]);
    expect(
      edsSettingDiagnostics(session).any(
        (d) => d.kind == EdsSettingDiagnosticKind.crossBoundaryCondition,
      ),
      isTrue,
    );
  });

  test('condition composition matches tokens instead of substrings', () {
    final key = EdsSettingKey<String>('languages', defaultValue: 'zh,en');
    final condition = EdsSettingCondition.all([
      EdsSettingCondition.contains(key, 'zh'),
      EdsSettingCondition.not(EdsSettingCondition.contains(key, 'z')),
      EdsSettingCondition.any([
        EdsSettingCondition.contains(key, 'en'),
        EdsSettingCondition.equals(key, 'other'),
      ]),
    ]);
    expect(condition.isSatisfied((_) => 'zh, en'), isTrue);
    expect(condition.isSatisfied((_) => 'zh'), isFalse);
  });
}
