import 'package:easy_design_system/easy_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('progress normalizes finite and non-finite inputs', () {
    expect(EdsProgressStatusBar.normalizedFraction(null), isNull);
    expect(EdsProgressStatusBar.normalizedFraction(double.nan), isNull);
    expect(EdsProgressStatusBar.normalizedFraction(double.infinity), isNull);
    expect(EdsProgressStatusBar.normalizedFraction(-1), 0);
    expect(EdsProgressStatusBar.normalizedFraction(0.5), 0.5);
    expect(EdsProgressStatusBar.normalizedFraction(2), 1);
    expect(EdsProgressStatusBar.normalizedOpacity(double.nan), 0.20);
    expect(EdsProgressStatusBar.normalizedOpacity(-1), 0);
    expect(EdsProgressStatusBar.normalizedOpacity(2), 1);
  });

  testWidgets('breadcrumb activates only enabled destinations', (tester) async {
    var count = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EdsBreadcrumb(
            items: [
              EdsBreadcrumbItem(
                id: 'home',
                title: 'Home',
                action: () => count++,
              ),
              EdsBreadcrumbItem(
                id: 'disabled',
                title: 'Disabled',
                isEnabled: false,
                action: () => count += 10,
              ),
              EdsBreadcrumbItem(
                id: 'current',
                title: 'Current',
                isCurrent: true,
                action: () => count += 100,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Home'));
    await tester.tap(find.text('Disabled'));
    await tester.tap(find.text('Current'));
    expect(count, 1);
  });

  testWidgets('breadcrumb wraps nodes and supports long titles',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 120,
              child: EdsBreadcrumb(
                items: [
                  EdsBreadcrumbItem(id: 'a', title: 'First'),
                  EdsBreadcrumbItem(
                    id: 'b',
                    title: 'Second long destination',
                    isCurrent: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getTopLeft(find.text('Second long destination')).dy,
      greaterThan(tester.getTopLeft(find.text('First')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('progress status supports wrapping and indeterminate mode',
      (tester) async {
    const message = 'A long progress message that can wrap';
    Widget host(double? fraction) => MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 150,
                child: EdsProgressStatusBar(
                  message,
                  fractionCompleted: fraction,
                ),
              ),
            ),
          ),
        );
    await tester.pumpWidget(host(0.5));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(FractionallySizedBox), findsOneWidget);
    final size = tester.getSize(find.byType(EdsProgressStatusBar));
    expect(size.width, 150);
    expect(size.height, greaterThan(34));
    await tester.pumpWidget(host(double.nan));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(FractionallySizedBox), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
