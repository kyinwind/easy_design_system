import 'package:flutter/foundation.dart';

import '../model/eds_setting_declaration.dart';
import '../model/eds_setting_value.dart';
import '../store/eds_setting_store.dart';
import 'eds_setting_session_binding.dart';
import 'eds_setting_page_update.dart';

enum EdsSettingConflictResolution { keepDraft, loadLatest }

class EdsSettingConflict implements Exception {
  const EdsSettingConflict(this.address, this.baseline, this.current);

  final EdsSettingAddress address;
  final Object? baseline;
  final Object? current;
}

class EdsSettingValidationFailure implements Exception {
  EdsSettingValidationFailure(List<EdsSettingIssue> issues)
      : issues = List.unmodifiable(issues);

  final List<EdsSettingIssue> issues;
}

/// Failed compensation means the session cannot claim consistency.
class EdsSettingApplyFailure implements Exception {
  EdsSettingApplyFailure(this.cause, List<EdsSettingAddress> failedRollbacks)
      : failedRollbacks = List.unmodifiable(failedRollbacks);

  final Object cause;
  final List<EdsSettingAddress> failedRollbacks;

  bool get needsReconciliation => failedRollbacks.isNotEmpty;
}

class EdsSettingChange {
  const EdsSettingChange(this.itemId, this.address, this.oldRaw, this.newRaw);

  final String itemId;
  final EdsSettingAddress address;
  final Object? oldRaw;
  final Object? newRaw;
}

class EdsSettingChangeSet {
  EdsSettingChangeSet(this.target, List<EdsSettingChange> changes)
      : changes = List.unmodifiable(changes);

  final EdsCommitTarget? target;
  final List<EdsSettingChange> changes;
}

/// Synchronous session; one notification per successful logical mutation.
/// The caller owns and disposes it. No asynchronous or cross-process locking.
class EdsSettingSession extends ChangeNotifier
    implements EdsSettingSessionBinding {
  EdsSettingSession({
    required EdsSettingPage page,
    required this.store,
    this.onCommitted,
  }) : _page = page {
    for (final section in page.sections) {
      for (final item in section.items) {
        _items[item.id] = item;
        _addressIds[item.source.address] = item.id;
        _sections[item.id] = section;
        try {
          final raw = item.source.readRaw(store);
          item.source.decode(raw);
          _raw[item.id] = raw;
        } catch (_) {
          _unreadable.add(item.id);
        }
      }
    }
  }

  EdsSettingPage _page;

  EdsSettingPage get page => _page;
  final EdsSettingStore store;
  final ValueChanged<EdsSettingChangeSet>? onCommitted;
  final _items = <String, EdsSettingItem<Object>>{};
  final _sections = <String, EdsSettingSection>{};
  final _raw = <String, Object?>{};
  final _unreadable = <String>{};

  Set<String> get unreadableItemIds => Set.unmodifiable(_unreadable);

  void _requireReadable(String id) {
    if (_unreadable.contains(id)) {
      throw StateError('Setting read failed: $id');
    }
  }

  bool _hasUnreadableDependency(String id) {
    final refs = _item(id).visibility?.condition.references;
    return refs != null &&
        _items.values.any((item) =>
            _unreadable.contains(item.id) &&
            refs.contains(item.source.address));
  }

  final _drafts = <String, Object?>{};
  final _addressIds = <EdsSettingAddress, String>{};
  bool _busy = false;
  bool _needsReconciliation = false;

  bool get isLoaded => true;

  bool get isBusy => _busy;

  bool get needsReconciliation => _needsReconciliation;

  bool get isDirty => _drafts.isNotEmpty;

  Set<String> get dirtyItemIds => Set.unmodifiable(_drafts.keys);

  EdsSettingItem<Object> _item(String id) =>
      _items[id] ?? (throw ArgumentError('Unknown item: $id'));

  EdsCommitTarget? targetFor(String id) {
    _item(id);
    return page.targetFor(_sections[id]!);
  }

  Object? _effectiveRaw(String id) =>
      _drafts.containsKey(id) ? _drafts[id] : _raw[id];

  T value<T extends Object>(EdsSettingItem<T> item) {
    if (!identical(_item(item.id), item)) {
      throw ArgumentError('Item is not part of this declaration');
    }
    _requireReadable(item.id);
    return item.source.decode(_effectiveRaw(item.id)).value;
  }

  Object valueFor(String id) {
    _requireReadable(id);
    return _item(id).source.decode(_effectiveRaw(id)).value;
  }

  EdsSettingValueOrigin originFor(String id) {
    _requireReadable(id);
    return _item(id).source.decode(_effectiveRaw(id)).origin;
  }

  Object? _conditionValue(String observer, EdsSettingAddress address) {
    final id = _addressIds[address];
    if (id == null) return null;
    final target = targetFor(observer);
    final useDraft = target != null && target == targetFor(id);
    final raw = useDraft ? _effectiveRaw(id) : _raw[id];
    return _item(id).source.decode(raw).value;
  }

  bool isVisible(String id) {
    if (_unreadable.contains(id)) return true;
    if (_hasUnreadableDependency(id)) return false;
    final visibility = _item(id).visibility;
    return visibility?.visible((address) => _conditionValue(id, address)) ??
        true;
  }

  bool isEnabled(String id) {
    final item = _item(id);
    return !_unreadable.contains(id) &&
        !_hasUnreadableDependency(id) &&
        !item.isDisabled &&
        isVisible(id) &&
        (item.visibility?.enabled(
              (address) => _conditionValue(id, address),
            ) ??
            true);
  }

  bool isDirtyFor(EdsCommitTarget target) =>
      _drafts.keys.any((id) => targetFor(id) == target);

  void _guard() {
    if (_busy) throw StateError('Session mutation is already in progress');
    if (_needsReconciliation) {
      throw StateError('Reload required after failed rollback');
    }
  }

  void setValue<T extends Object>(EdsSettingItem<T> item, T value) {
    if (!identical(_item(item.id), item)) {
      throw ArgumentError('Item is not part of this declaration');
    }
    setValueFor(item.id, value);
  }

  void setValueFor(String id, Object value) {
    final item = _item(id);
    if (!item.source.accepts(value)) throw ArgumentError('Invalid value');
    _change(id, value);
  }

  /// Reset stored keys by removing them; computed values use their default.
  void reset(String id) {
    final source = _item(id).source;
    if (source.address.isComputed && source.defaultValue == null) {
      throw StateError('Computed source has no default');
    }
    _change(id, source.address.isComputed ? source.defaultValue : null);
  }

  void _change(String id, Object? raw) {
    _guard();
    if (!isEnabled(id)) throw StateError('Setting is disabled or hidden');
    if (edsSameSettingValue(_effectiveRaw(id), raw)) return;
    final target = targetFor(id);
    if (target == null) {
      _commit({id: raw}, null);
    } else {
      if (edsSameSettingValue(_raw[id], raw)) {
        _drafts.remove(id);
      } else {
        _drafts[id] = raw;
      }
      notifyListeners();
    }
  }

  List<String> _idsFor(EdsCommitTarget target) =>
      _items.keys.where((id) => targetFor(id) == target).toList();

  void revert(EdsCommitTarget target) {
    _guard();
    final ids = _idsFor(target).where(_drafts.containsKey).toList();
    if (ids.isEmpty) return;
    for (final id in ids) {
      _drafts.remove(id);
    }
    notifyListeners();
  }

  EdsSettingChangeSet apply(EdsCommitTarget target) {
    _guard();
    final proposed = <String, Object?>{
      for (final id in _idsFor(target))
        if (_drafts.containsKey(id)) id: _drafts[id],
    };
    return _commit(proposed, target);
  }

  List<EdsSettingIssue> _validate(Map<String, Object?> proposed) {
    final values = <EdsSettingAddress, Object>{};
    // Only the active commit boundary participates; other drafts stay local.
    for (final entry in _items.entries) {
      final id = entry.key;
      final raw = proposed.containsKey(id) ? proposed[id] : _raw[id];
      values[entry.value.source.address] = entry.value.source.decode(raw).value;
    }
    final reading = EdsSettingDraftReading(values);
    final issues = <EdsSettingIssue>[];
    final sections = <EdsSettingSection>{};
    for (final id in proposed.keys) {
      final item = _item(id);
      issues.addAll(item.validator?.call(reading) ?? const []);
      sections.add(_sections[id]!);
    }
    for (final section in sections) {
      issues.addAll(section.validator?.call(reading) ?? const []);
    }
    issues.addAll(page.validator?.call(reading) ?? const []);
    return issues;
  }

  EdsSettingChangeSet _commit(
    Map<String, Object?> proposed,
    EdsCommitTarget? target,
  ) {
    if (proposed.isEmpty) return EdsSettingChangeSet(target, const []);
    if (_unreadable.isNotEmpty) {
      throw StateError('Reload unreadable settings before committing');
    }
    _busy = true;
    late EdsSettingChangeSet result;
    try {
      final issues = _validate(proposed);
      if (issues.any((i) => i.severity == EdsSettingIssueSeverity.blocking)) {
        throw EdsSettingValidationFailure(issues);
      }
      final changes = <EdsSettingChange>[];
      for (final entry in proposed.entries) {
        final source = _item(entry.key).source;
        final latest = source.readRaw(store);
        if (!edsSameSettingValue(latest, _raw[entry.key])) {
          throw EdsSettingConflict(source.address, _raw[entry.key], latest);
        }
        changes.add(EdsSettingChange(
          entry.key,
          source.address,
          latest,
          entry.value,
        ));
      }
      _persist(changes);
      for (final entry in proposed.entries) {
        _raw[entry.key] = entry.value;
        _drafts.remove(entry.key);
      }
      result = EdsSettingChangeSet(target, changes);
    } finally {
      _busy = false;
    }
    notifyListeners();
    _notifyCommitted(result);
    return result;
  }

  void _notifyCommitted(EdsSettingChangeSet result) {
    try {
      onCommitted?.call(result);
    } catch (error, stack) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'SettingKit',
        context: ErrorDescription('reporting a completed setting commit'),
      ));
    }
  }

  void _persist(List<EdsSettingChange> changes) {
    if (store.supportsAtomicBatch &&
        changes.every((change) => !change.address.isComputed)) {
      try {
        store.commitBatch([
          for (final change in changes)
            EdsSettingWrite(change.address, change.newRaw),
        ]);
      } catch (error) {
        throw EdsSettingApplyFailure(error, const []);
      }
      return;
    }
    final written = <EdsSettingChange>[];
    try {
      for (final change in changes) {
        _item(change.itemId).source.writeRaw(store, change.newRaw);
        written.add(change);
      }
    } catch (error) {
      final failed = <EdsSettingAddress>[];
      for (final change in written.reversed) {
        try {
          _item(change.itemId).source.writeRaw(store, change.oldRaw);
        } catch (_) {
          failed.add(change.address);
        }
      }
      _needsReconciliation = failed.isNotEmpty;
      if (_needsReconciliation) notifyListeners();
      throw EdsSettingApplyFailure(error, failed);
    }
  }

  /// Replaces declaration without writing storage or discarding dirty values.
  void updatePage(
    EdsSettingPage next, {
    EdsSettingPageUpdatePolicy policy = EdsSettingPageUpdatePolicy.displayOnly,
  }) {
    _guard();
    if (_unreadable.isNotEmpty) {
      throw StateError('Reload unreadable settings before updating page');
    }
    final plan = EdsSettingPageUpdatePlan(
      previous: page,
      next: next,
      dirtyIds: dirtyItemIds,
      policy: policy,
    );
    final items = <String, EdsSettingItem<Object>>{};
    final sections = <String, EdsSettingSection>{};
    final addresses = <EdsSettingAddress, String>{};
    final raw = <String, Object?>{};
    for (final section in next.sections) {
      for (final item in section.items) {
        items[item.id] = item;
        sections[item.id] = section;
        addresses[item.source.address] = item.id;
        raw[item.id] = plan.preserved.contains(item.id)
            ? _raw[item.id]
            : item.source.readRaw(store);
        item.source.decode(raw[item.id]);
      }
    }
    _page = next;
    _items
      ..clear()
      ..addAll(items);
    _sections
      ..clear()
      ..addAll(sections);
    _addressIds
      ..clear()
      ..addAll(addresses);
    _raw
      ..clear()
      ..addAll(raw);
    notifyListeners();
  }

  /// Explicitly resolve an externally changed baseline.
  void resolveConflict(String id, EdsSettingConflictResolution resolution) {
    _guard();
    final source = _item(id).source;
    final latest = source.readRaw(store);
    source.decode(latest);
    _raw[id] = latest;
    _unreadable.remove(id);
    if (resolution == EdsSettingConflictResolution.loadLatest ||
        (_drafts.containsKey(id) && edsSameSettingValue(_drafts[id], latest))) {
      _drafts.remove(id);
    }
    notifyListeners();
  }

  /// Reload without silently discarding drafts. A dirty session must resolve
  /// conflicts explicitly; reconciliation requires explicit discard consent.
  void reload({bool discardDrafts = false}) {
    if (_busy) throw StateError('Session is busy');
    if (_needsReconciliation && !discardDrafts) {
      throw StateError('Explicit discard required for reconciliation');
    }
    final next = <String, Object?>{};
    final failures = <String>{};
    for (final entry in _items.entries) {
      final source = entry.value.source;
      Object? raw;
      try {
        raw = source.readRaw(store);
        source.decode(raw);
      } catch (_) {
        failures.add(entry.key);
        if (_raw.containsKey(entry.key)) next[entry.key] = _raw[entry.key];
        continue;
      }
      if (!discardDrafts &&
          _drafts.containsKey(entry.key) &&
          !edsSameSettingValue(raw, _raw[entry.key])) {
        throw EdsSettingConflict(source.address, _raw[entry.key], raw);
      }
      next[entry.key] = raw;
    }
    if (discardDrafts) _drafts.clear();
    _raw
      ..clear()
      ..addAll(next);
    _unreadable
      ..clear()
      ..addAll(failures);
    if (failures.isEmpty) _needsReconciliation = false;
    notifyListeners();
  }
}
