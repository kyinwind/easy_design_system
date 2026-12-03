import 'package:easy_design_system/easy_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('progress and style normalize invalid values', () {
    expect(EdsCircularProgress.normalized(double.nan), 0);
    expect(EdsCircularProgress.normalized(double.infinity), 0);
    expect(EdsCircularProgress.normalized(-1), 0);
    expect(EdsCircularProgress.normalized(2), 1);
    const style = EdsCircularProgressStyle();
    expect(style.resolvedDiameter, 160);
    expect(style.innerDiameter, 128);
    const invalid = EdsCircularProgressStyle(
      diameter: -1,
      ringWidth: double.nan,
      ringSpacing: double.infinity,
    );
    expect(invalid.resolvedDiameter, 44);
    expect(invalid.innerDiameter, greaterThan(0));
  });

  testWidgets('only center activates and host owns state', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: EdsCircularProgressButton(
              progress: .42,
              state: EdsProgressButtonState.idle,
              action: () => taps++,
            ),
          ),
        ),
      ),
    );
    final center = tester.getCenter(find.byType(EdsCircularProgress));
    await tester.tapAt(center + const Offset(77, 0));
    expect(taps, 0);
    await tester.tapAt(center);
    expect(taps, 1);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('42%'), findsOneWidget);
  });

  testWidgets('value placement and disabled center are supported',
      (tester) async {
    Widget host(EdsProgressValuePlacement placement) => MaterialApp(
          home: Scaffold(
            body: Center(
              child: EdsCircularProgressButton(
                progress: .5,
                state: EdsProgressButtonState.paused,
                valuePlacement: placement,
                valueText: '5 / 10',
              ),
            ),
          ),
        );
    await tester.pumpWidget(host(EdsProgressValuePlacement.top));
    expect(find.text('5 / 10'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);
    expect(
      tester.getCenter(find.text('5 / 10')).dy,
      lessThan(tester.getCenter(find.byType(EdsCircularProgress)).dy),
    );
    await tester.pumpWidget(host(EdsProgressValuePlacement.hidden));
    expect(find.text('5 / 10'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
