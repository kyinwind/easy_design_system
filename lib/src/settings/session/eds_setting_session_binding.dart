import 'dart:async';

import 'package:flutter/foundation.dart';

import '../model/eds_setting_declaration.dart';
import '../model/eds_setting_value.dart';
import 'eds_setting_session.dart';

/// Shared presentation contract; concrete sessions retain their native APIs.
abstract interface class EdsSettingSessionBinding implements Listenable {
  EdsSettingPage get page;
  bool get isLoaded;
  bool get isBusy;
  bool get isDirty;
  bool get needsReconciliation;
  Set<String> get dirtyItemIds;
  Set<String> get unreadableItemIds;

  EdsCommitTarget? targetFor(String id);
  Object valueFor(String id);
  EdsSettingValueOrigin originFor(String id);
  bool isVisible(String id);
  bool isEnabled(String id);
  bool isDirtyFor(EdsCommitTarget target);

  FutureOr<void> setValueFor(String id, Object value);
  FutureOr<void> reset(String id);
  FutureOr<void> revert(EdsCommitTarget target);
  FutureOr<EdsSettingChangeSet> apply(EdsCommitTarget target);
  FutureOr<void> resolveConflict(
    String id,
    EdsSettingConflictResolution resolution,
  );
  FutureOr<void> reload({bool discardDrafts = false});
}
