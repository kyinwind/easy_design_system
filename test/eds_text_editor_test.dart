import 'package:easy_design_system/easy_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('font scale clamps and controller notifies only on changes', () {
    var changes = 0;
    final zoom = EdsFontZoomController(onChanged: (_) => changes++);
    addTearDown(zoom.dispose);
    expect(zoom.fontSize, 13);
    zoom.setFontSize(100);
    expect(zoom.fontSize, 40);
    zoom.increase();
    expect(changes, 1);
    zoom.reset();
    expect(zoom.fontSize, 13);
    zoom.decrease();
    expect(zoom.fontSize, 12);
    expect(changes, 3);
    expect(EdsFontScale.body.clamp(double.nan), 13);
  });

  testWidgets('zoom preserves text and selection', (tester) async {
    final text = TextEditingController(text: 'Hello world');
    final zoom = EdsFontZoomController();
    addTearDown(text.dispose);
    addTearDown(zoom.dispose);
    text.selection = const TextSelection(baseOffset: 1, extentOffset: 4);
    final original = text.value;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EdsTextEditor(controller: text, zoomController: zoom),
        ),
      ),
    );
    zoom.increase();
    await tester.pump();
    expect(text.value, original);
    expect(
        tester.widget<TextField>(find.byType(TextField)).style?.fontSize, 14);
  });

  testWidgets('font updates wait for active IME composition', (tester) async {
    final text = TextEditingController.fromValue(
      const TextEditingValue(
        text: 'abc',
        selection: TextSelection.collapsed(offset: 3),
        composing: TextRange(start: 0, end: 3),
      ),
    );
    final zoom = EdsFontZoomController();
    addTearDown(text.dispose);
    addTearDown(zoom.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EdsTextEditor(controller: text, zoomController: zoom),
        ),
      ),
    );
    zoom.setFontSize(20);
    await tester.pump();
    expect(text.value.composing, const TextRange(start: 0, end: 3));
    expect(
        tester.widget<TextField>(find.byType(TextField)).style?.fontSize, 13);
    text.clearComposing();
    await tester.pump();
    expect(
        tester.widget<TextField>(find.byType(TextField)).style?.fontSize, 20);
  });

  testWidgets('focused editor handles Ctrl zoom and read-only configuration',
      (tester) async {
    final text = TextEditingController(text: 'Read only');
    final zoom = EdsFontZoomController();
    addTearDown(text.dispose);
    addTearDown(zoom.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.windows),
        home: Scaffold(
          body: EdsTextEditor(
            controller: text,
            zoomController: zoom,
            autofocus: true,
            configuration: const EdsTextEditorConfiguration(isEditable: false),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.equal);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(zoom.fontSize, 14);
    expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);
    expect(text.text, 'Read only');
  });
}
