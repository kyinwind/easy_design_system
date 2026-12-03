import 'package:easy_design_system/easy_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('off-grid upper bound remains reachable and reversible', () {
    const scale = EdsValueScale(min: 100, max: 495, step: 100);
    expect(scale.normalized(double.nan), 100);
    expect(scale.advanced(400, 1), 495);
    expect(scale.advanced(495, -1), 400);
    expect(scale.advanced(495, -2), 300);
    expect(scale.fraction(495), 1);
    final ticks = scale.visibleTicks(400, radius: 10);
    expect(ticks.last.value, 495);
    expect(ticks.last.major, isTrue);
  });

  test('invalid ranges and tick radius are bounded', () {
    const invalid = EdsValueScale(min: 10, max: 0, step: 1);
    expect(invalid.isValid, isFalse);
    expect(invalid.normalized(5), 0);
    const scale = EdsValueScale(min: 0, max: 10000, step: 1);
    expect(
        scale.visibleTicks(5000, radius: 9999).length, lessThanOrEqualTo(502));
  });

  testWidgets('duration picker uses caller units and controlled step',
      (tester) async {
    double value = 300;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => EdsDurationPicker(
              value: value,
              min: 100,
              max: 500,
              step: 10,
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      ),
    );
    expect(find.text('300 ms'), findsOneWidget);
    await tester.tap(find.byTooltip('Increase'));
    await tester.pumpAndSettle();
    expect(value, 310);
    expect(find.text('310 ms'), findsOneWidget);
  });

  testWidgets('minimal ruler hides header and allows drag', (tester) async {
    double value = 300;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => EdsValuePicker(
              value: value,
              min: 100,
              max: 500,
              step: 10,
              style: EdsValuePickerStyle.ruler,
              rulerConfiguration: EdsRulerConfiguration.minimal,
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      ),
    );
    expect(find.byTooltip('Increase'), findsNothing);
    expect(find.byTooltip('Decrease'), findsNothing);
    await tester.drag(find.byType(EdsValuePicker), const Offset(-60, 0));
    await tester.pumpAndSettle();
    expect(value, greaterThan(300));
    expect(tester.takeException(), isNull);
  });
}
