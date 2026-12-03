import 'package:easy_design_system/easy_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('semantic roles, labels and explicit size follow Swift', () {
    final item = EdsActionItem(
      kind: EdsActionKind.delete,
      action: () {},
      size: EdsButtonSize.small,
    );
    expect(item.resolvedTitle(const Locale('zh')), '删除');
    expect(item.resolvedTitle(const Locale('en')), 'Delete');
    expect(item.resolvedRole, EdsButtonRole.danger);
    expect(
      item.resolvedAppearance(EdsButtonSize.large).size,
      EdsButtonSize.small,
    );
    expect(
      EdsActionShortcut.commandS.displayString(TargetPlatform.macOS),
      '⌘S',
    );
    expect(
      EdsActionShortcut.commandS.displayString(TargetPlatform.windows),
      'Ctrl+S',
    );
  });

  testWidgets('automatic layout switches to compact without a frame delay',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final items = [
      for (var i = 0; i < 3; i++)
        EdsActionItem(
          kind: EdsActionKind.save,
          title: 'Save document $i',
          action: () {},
        ),
    ];
    Widget host(double width) => MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: width, child: EdsActionBar(items)),
            ),
          ),
        );
    await tester.pumpWidget(host(1500));
    expect(find.byType(EdsCommandGroup), findsNothing);
    await tester.pumpWidget(host(250));
    expect(find.byType(EdsCommandGroup), findsOneWidget);
    final buttons = tester.widgetList<EdsButton>(find.byType(EdsButton));
    expect(
      buttons.every((b) => b.appearance.emphasis == EdsButtonEmphasis.plain),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('focused bar handles shortcut and excludes disabled commands',
      (tester) async {
    var saves = 0;
    var deletes = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.windows),
        home: Scaffold(
          body: EdsActionBar([
            EdsActionItem(
              kind: EdsActionKind.save,
              shortcut: EdsActionShortcut.commandS,
              action: () => saves++,
            ),
            EdsActionItem(
              kind: EdsActionKind.delete,
              enabled: false,
              shortcut: EdsActionShortcut.delete,
              action: () => deletes++,
            ),
          ]),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    expect(saves, 1);
    expect(deletes, 0);
  });
}
