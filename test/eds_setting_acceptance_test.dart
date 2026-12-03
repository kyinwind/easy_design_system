import 'dart:async';

import 'package:easy_design_system/eds_setting_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('stale action context cannot report into a later execution', () async {
    EdsSettingActionContext? oldContext;
    var runs = 0;
    final started = Completer<void>();
    final gate = Completer<void>();
    final controller = EdsSettingActionController(
      EdsSettingAction(run: (context) async {
        runs++;
        if (runs == 1) {
          oldContext = context;
          return;
        }
        context.reportProgress(0.2);
        started.complete();
        await gate.future;
      }),
    );
    addTearDown(controller.dispose);
    await controller.execute();
    final second = controller.execute();
    await started.future;
    oldContext!.reportProgress(0.9);
    expect(controller.progress, 0.2);
    expect(oldContext!.isCancelled, isTrue);
    gate.complete();
    await second;
    expect(controller.phase, EdsSettingActionPhase.succeeded);
  });

  test('post-commit callback error does not invalidate persisted success',
      () async {
    final key = EdsSettingKey<int>('size', defaultValue: 13);
    final item = EdsSettingItem(
      id: 'size',
      title: 'Size',
      source: EdsStoredSetting(key),
    );
    final page = EdsSettingPage(
      id: 'page',
      sections: [
        EdsSettingSection(id: 'editor', items: [item]),
      ],
    );
    final store = EdsInMemoryStore();
    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      final session = EdsSettingSession(
        page: page,
        store: store,
        onCommitted: (_) => throw StateError('Observer failed'),
      );
      addTearDown(session.dispose);
      session.setValue(item, 18);
      expect(store.read(key).value, 18);
      expect(session.value(item), 18);
      final asyncSession = EdsSettingAsyncSession(
        page: page,
        store: EdsAsyncStoreAdapter(store),
        onCommitted: (_) => throw StateError('Observer failed'),
      );
      addTearDown(asyncSession.dispose);
      await asyncSession.reload();
      await asyncSession.setValueFor('size', 20);
      expect(store.read(key).value, 20);
      expect(asyncSession.valueFor('size'), 20);
      expect(errors.length, 2);
    } finally {
      FlutterError.onError = previous;
    }
  });
}
