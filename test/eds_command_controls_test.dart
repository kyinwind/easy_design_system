import 'package:easy_design_system/easy_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('disabled menu does not disable the primary command',
      (tester) async {
    var count = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EdsSplitButton<String>(
            'Export',
            isMenuDisabled: true,
            action: () => count++,
            items: const [EdsMenuItem(value: 'pdf', label: 'PDF')],
            onSelected: (_) {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('Export'));
    await tester.tap(find.byTooltip('More actions'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(count, 1);
    expect(find.text('PDF'), findsNothing);
  });

  testWidgets('popover dismisses with outside tap and Escape', (tester) async {
    var presented = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => EdsCommandPopover(
              'Options',
              isPresented: presented,
              onChanged: (value) => setState(() => presented = value),
              content: const Text('Panel'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Panel'), findsOneWidget);
    await tester.tapAt(const Offset(700, 500));
    await tester.pumpAndSettle();
    expect(presented, isFalse);
    await tester.tap(find.text('Options'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(presented, isFalse);
    expect(find.text('Panel'), findsNothing);
  });

  testWidgets('command group wraps in a narrow viewport', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 100,
              child: EdsCommandGroup(
                children: [
                  EdsButton('First', action: () {}),
                  EdsButton('Second', action: () {}),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getTopLeft(find.text('Second')).dy,
      greaterThan(tester.getTopLeft(find.text('First')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('command group keeps child actions independent', (tester) async {
    var count = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EdsCommandGroup(
            children: [
              EdsButton('A', action: () => count++),
              EdsButton('B', action: () => count += 2),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('A'));
    await tester.tap(find.text('B'));
    expect(count, 3);
  });

  testWidgets('split button opens menu independently of primary action',
      (tester) async {
    var count = 0;
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EdsSplitButton<String>(
            'Export',
            isPrimaryDisabled: true,
            action: () => count++,
            items: const [EdsMenuItem(value: 'pdf', label: 'PDF')],
            onSelected: (value) => selected = value,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Export'), warnIfMissed: false);
    expect(count, 0);
    await tester.tap(find.byTooltip('More actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PDF'));
    await tester.pumpAndSettle();
    expect(selected, 'pdf');
  });

  testWidgets('controlled popover opens and closes from host state',
      (tester) async {
    var presented = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => EdsCommandPopover(
              'Options',
              isPresented: presented,
              onChanged: (value) => setState(() => presented = value),
              content: EdsButton(
                'Done',
                action: () => setState(() => presented = false),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Options'));
    await tester.pumpAndSettle();
    expect(presented, isTrue);
    expect(find.text('Done'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(presented, isFalse);
    expect(find.text('Done'), findsNothing);
  });
}
