import 'package:flutter/foundation.dart';

enum EdsSettingActionPhase {
  idle,
  preparing,
  awaitingConfirmation,
  running,
  succeeded,
  failed,
  cancelled,
}

class EdsSettingConfirmation {
  const EdsSettingConfirmation({
    required this.title,
    required this.confirmTitle,
    this.message,
    this.isDestructive = false,
  });

  final String title;
  final String confirmTitle;
  final String? message;
  final bool isDestructive;
}

typedef EdsSettingConfirm = Future<bool> Function(
  EdsSettingConfirmation confirmation,
);

/// Cooperative cancellation: the operation must check this context before
/// irreversible work. Cancellation is not a rollback of external effects.
class EdsSettingActionContext {
  EdsSettingActionContext._(this._cancelled, this._report);

  final bool Function() _cancelled;
  final ValueChanged<double?> _report;

  bool get isCancelled => _cancelled();

  void reportProgress(double? fraction) {
    if (!isCancelled) _report(fraction);
  }

  void checkCancelled() {
    if (isCancelled) throw const EdsSettingActionCancelled();
  }
}

class EdsSettingActionCancelled implements Exception {
  const EdsSettingActionCancelled();
}

class EdsSettingAction {
  const EdsSettingAction({
    required this.run,
    this.confirmation,
    this.prepare,
    this.cancelsOnDisappear = false,
  });

  final Future<void> Function(EdsSettingActionContext context) run;
  final EdsSettingConfirmation? confirmation;
  final Future<EdsSettingConfirmation?> Function()? prepare;
  final bool cancelsOnDisappear;
}

/// Host-owned controller. One execution at a time, including confirmation.
/// A cancellation request does not free the execution slot until it settles.
class EdsSettingActionController extends ChangeNotifier {
  EdsSettingActionController(this.action);

  final EdsSettingAction action;
  EdsSettingActionPhase _phase = EdsSettingActionPhase.idle;
  double? _progress;
  Object? _error;
  bool _active = false;
  bool _cancelRequested = false;
  bool _disposed = false;
  int _generation = 0;

  EdsSettingActionPhase get phase => _phase;
  double? get progress => _progress;
  Object? get error => _error;
  bool get isBusy => _active;
  bool get cancellationRequested => _cancelRequested;

  void _publish(EdsSettingActionPhase phase) {
    _phase = phase;
    if (!_disposed) notifyListeners();
  }

  void cancel() {
    if (!_active || _cancelRequested) return;
    _cancelRequested = true;
    if (!_disposed) notifyListeners();
  }

  void onDisappear() {
    if (action.cancelsOnDisappear) cancel();
  }

  Future<void> execute({EdsSettingConfirm? confirm}) async {
    if (_disposed) throw StateError('Action controller disposed');
    if (_active) throw StateError('Action already running');
    _active = true;
    final generation = ++_generation;
    _cancelRequested = false;
    _error = null;
    _progress = null;
    final context = EdsSettingActionContext._(
      () =>
          !_active ||
          generation != _generation ||
          _cancelRequested ||
          _disposed,
      (fraction) {
        if (!_active || _phase != EdsSettingActionPhase.running) return;
        _progress = fraction == null || !fraction.isFinite
            ? null
            : fraction.clamp(0.0, 1.0).toDouble();
        if (!_disposed) notifyListeners();
      },
    );
    var result = EdsSettingActionPhase.succeeded;
    try {
      _publish(EdsSettingActionPhase.preparing);
      final prepared = await action.prepare?.call();
      context.checkCancelled();
      final confirmation = prepared ?? action.confirmation;
      if (confirmation != null) {
        if (confirm == null) {
          throw StateError('Confirmation presenter required');
        }
        _publish(EdsSettingActionPhase.awaitingConfirmation);
        if (!await confirm(confirmation)) {
          throw const EdsSettingActionCancelled();
        }
      }
      context.checkCancelled();
      _publish(EdsSettingActionPhase.running);
      await action.run(context);
      context.checkCancelled();
    } on EdsSettingActionCancelled {
      result = EdsSettingActionPhase.cancelled;
    } catch (error) {
      _error = error;
      result = EdsSettingActionPhase.failed;
    } finally {
      _active = false;
      _publish(result);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelRequested = true;
    super.dispose();
  }
}
