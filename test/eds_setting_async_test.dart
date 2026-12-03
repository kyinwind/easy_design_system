import 'dart:async';

import 'package:easy_design_system/eds_setting_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('action prepares, confirms, runs and reports bounded progress', () async {
    final events = <String>[];
    final controller = EdsSettingActionController(
      EdsSettingAction(
        prepare: () async {
          events.add('prepare');
          return const EdsSettingConfirmation(
            title: 'Confirm',
            confirmTitle: 'Run',
          );
        },
        run: (context) async {
          events.add('run');
          context.reportProgress(2);
        },
      ),
    );
    addTearDown(controller.dispose);
    await controller.execute(confirm: (_) async {
      events.add('confirm');
      return true;
    });
    expect(events, ['prepare', 'confirm', 'run']);
    expect(controller.phase, EdsSettingActionPhase.succeeded);
    expect(controller.progress, 1);
  });

  test('declined confirmation does not execute', () async {
    var ran = false;
    final controller = EdsSettingActionController(
      EdsSettingAction(
        confirmation: const EdsSettingConfirmation(
          title: 'Confirm',
          confirmTitle: 'Run',
        ),
        run: (_) async => ran = true,
      ),
    );
    addTearDown(controller.dispose);
    await controller.execute(confirm: (_) async => false);
    expect(ran, isFalse);
    expect(controller.phase, EdsSettingActionPhase.cancelled);
  });

  test('cancellation holds the execution slot until completion', () async {
    final gate = Completer<void>();
    final started = Completer<void>();
    final controller = EdsSettingActionController(
      EdsSettingAction(run: (context) async {
        started.complete();
        await gate.future;
        context.checkCancelled();
      }),
    );
    addTearDown(controller.dispose);
    final execution = controller.execute();
    await started.future;
    controller.cancel();
    expect(controller.isBusy, isTrue);
    await expectLater(controller.execute(), throwsStateError);
    gate.complete();
    await execution;
    expect(controller.phase, EdsSettingActionPhase.cancelled);
    expect(controller.isBusy, isFalse);
  });

  test('async transaction serializes writes and detects stale baselines',
      () async {
    const address = EdsSettingAddress('value');
    final store = EdsInMemoryStore();
    final transaction = EdsSettingAsyncTransaction(EdsAsyncStoreAdapter(store));
    final first = transaction.commit(
      const [EdsSettingWrite(address, 1)],
      expected: const {address: null},
    );
    final second = transaction.commit(
      const [EdsSettingWrite(address, 2)],
      expected: const {address: null},
    );
    await Future.wait([
      first,
      expectLater(second, throwsA(isA<EdsAsyncTransactionConflict>())),
    ]);
    expect(store.readRaw(address), 1);
    await transaction.commit(
      const [EdsSettingWrite(address, 3)],
      expected: const {address: 1},
    );
    expect(store.readRaw(address), 3);
  });
}
