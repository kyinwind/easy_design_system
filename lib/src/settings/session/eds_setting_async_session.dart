import 'package:flutter/foundation.dart';

import '../model/eds_setting_declaration.dart';
import '../model/eds_setting_value.dart';
import '../store/eds_setting_async_store.dart';
import '../store/eds_setting_async_transaction.dart';
import '../store/eds_setting_store.dart';
import 'eds_setting_session.dart';
import 'eds_setting_session_binding.dart';
import 'eds_setting_page_update.dart';

/// Async counterpart to the synchronous session. Only stored sources are
/// supported. Explicit load precedes editing; one operation may be in flight.
/// Immediate changes are optimistic; staged commits publish after success.
class EdsSettingAsyncSession extends ChangeNotifier
    implements EdsSettingSessionBinding {
  EdsSettingAsyncSession({
    required EdsSettingPage page,
    required this.store,
    this.onCommitted,
  })  : _page = page,
        _transaction = EdsSettingAsyncTransaction(store) {
    for (final section in page.sections) {
      for (final item in section.items) {
        if (item.source.address.isComputed) {
          throw ArgumentError('Async session requires stored sources');
        }
        _items[item.id] = item;
        _targets[item.id] = page.targetFor(section);
      }
    }
  }

  EdsSettingPage _page;

  EdsSettingPage get page => _page;
  final EdsSettingAsyncStore store;
  final ValueChanged<EdsSettingChangeSet>? onCommitted;
  EdsSettingAsyncTransaction _transaction;
  final _items = <String, EdsSettingItem<Object>>{};
  final _targets = <String, EdsCommitTarget?>{};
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
  final _optimistic = <String, Object?>{};
  bool _loaded = false;
  bool _busy = false;
  bool _disposed = false;

  bool get isLoaded => _loaded;
  bool get isBusy => _busy;
  bool get isDirty => _drafts.isNotEmpty;
  bool get needsReconciliation => _transaction.needsReconciliation;
  Set<String> get dirtyItemIds => Set.unmodifiable(_drafts.keys);

  void _publish() {
    if (!_disposed) notifyListeners();
  }

  void _guard({bool loading = false}) {
    if (_disposed || _busy) throw StateError('Session unavailable');
    if (!loading && (!_loaded || needsReconciliation)) {
      throw StateError('Load or reconcile before editing');
    }
  }

  EdsSettingItem<Object> _item(String id) =>
      _items[id] ?? (throw ArgumentError('Unknown item: $id'));

  Object? _effective(String id) {
    if (_optimistic.containsKey(id)) return _optimistic[id];
    if (_drafts.containsKey(id)) return _drafts[id];
    return _raw[id];
  }

  Object valueFor(String id) {
    if (!_loaded) throw StateError('Session not loaded');
    _requireReadable(id);
    return _item(id).source.decode(_effective(id)).value;
  }

  EdsCommitTarget? targetFor(String id) {
    _item(id);
    return _targets[id];
  }

  EdsSettingValueOrigin originFor(String id) {
    if (!_loaded) throw StateError('Session not loaded');
    _requireReadable(id);
    return _item(id).source.decode(_effective(id)).origin;
  }

  bool isDirtyFor(EdsCommitTarget target) =>
      _drafts.keys.any((id) => _targets[id] == target);

  Future<void> reload({bool discardDrafts = false}) async {
    _guard(loading: true);
    if (needsReconciliation && !discardDrafts) {
      throw StateError('Explicit discard required for reconciliation');
    }
    _busy = true;
    _publish();
    try {
      final next = <String, Object?>{};
      final failures = <String>{};
      for (final item in _items.values) {
        final address = item.source.address;
        Object? raw;
        try {
          raw = await store.readRaw(address);
          item.source.decode(raw);
        } catch (_) {
          failures.add(item.id);
          if (_raw.containsKey(item.id)) next[item.id] = _raw[item.id];
          continue;
        }
        if (!discardDrafts &&
            _drafts.containsKey(item.id) &&
            !edsSameSettingValue(raw, _raw[item.id])) {
          throw EdsSettingConflict(address, _raw[item.id], raw);
        }
        next[item.id] = raw;
      }
      _raw
        ..clear()
        ..addAll(next);
      if (discardDrafts) _drafts.clear();
      _unreadable
        ..clear()
        ..addAll(failures);
      if (failures.isEmpty) _transaction = EdsSettingAsyncTransaction(store);
      _loaded = true;
    } finally {
      _busy = false;
      _publish();
    }
  }

  Object? _lookup(String observer, EdsSettingAddress address) {
    for (final item in _items.values) {
      if (item.source.address != address) continue;
      final target = _targets[observer];
      final useDraft = target != null && target == _targets[item.id];
      final raw = useDraft ? _effective(item.id) : _raw[item.id];
      return item.source.decode(raw).value;
    }
    return null;
  }

  bool isVisible(String id) {
    if (_unreadable.contains(id)) return true;
    if (_hasUnreadableDependency(id)) return false;
    return _item(id).visibility?.visible((a) => _lookup(id, a)) ?? true;
  }

  bool isEnabled(String id) {
    final item = _item(id);
    return !_unreadable.contains(id) &&
        !_hasUnreadableDependency(id) &&
        !item.isDisabled &&
        isVisible(id) &&
        (item.visibility?.enabled((a) => _lookup(id, a)) ?? true);
  }

  Future<void> setValueFor(String id, Object value) async {
    if (!_item(id).source.accepts(value)) {
      throw ArgumentError('Invalid setting value');
    }
    await _change(id, value);
  }

  Future<void> reset(String id) => _change(id, null);

  Future<void> _change(String id, Object? value) async {
    _guard();
    if (!isEnabled(id)) throw StateError('Setting disabled or hidden');
    if (edsSameSettingValue(_effective(id), value)) return;
    if (_targets[id] != null) {
      if (edsSameSettingValue(_raw[id], value)) {
        _drafts.remove(id);
      } else {
        _drafts[id] = value;
      }
      _publish();
      return;
    }
    await _commit({id: value}, null, optimistic: true);
  }

  void revert(EdsCommitTarget target) {
    _guard();
    _drafts.removeWhere((id, _) => _targets[id] == target);
    _publish();
  }

  Future<EdsSettingChangeSet> apply(EdsCommitTarget target) {
    _guard();
    return _commit({
      for (final entry in _drafts.entries)
        if (_targets[entry.key] == target) entry.key: entry.value,
    }, target);
  }

  void _validate(Map<String, Object?> proposed) {
    final values = <EdsSettingAddress, Object>{};
    for (final item in _items.values) {
      final raw =
          proposed.containsKey(item.id) ? proposed[item.id] : _raw[item.id];
      values[item.source.address] = item.source.decode(raw).value;
    }
    final reading = EdsSettingDraftReading(values);
    final issues = <EdsSettingIssue>[];
    for (final section in page.sections) {
      var changed = false;
      for (final item in section.items) {
        if (!proposed.containsKey(item.id)) continue;
        changed = true;
        issues.addAll(item.validator?.call(reading) ?? const []);
      }
      if (changed) {
        issues.addAll(section.validator?.call(reading) ?? const []);
      }
    }
    issues.addAll(page.validator?.call(reading) ?? const []);
    if (issues.any((i) => i.severity == EdsSettingIssueSeverity.blocking)) {
      throw EdsSettingValidationFailure(issues);
    }
  }

  Future<EdsSettingChangeSet> _commit(
    Map<String, Object?> proposed,
    EdsCommitTarget? target, {
    bool optimistic = false,
  }) async {
    if (proposed.isEmpty) return EdsSettingChangeSet(target, const []);
    if (_unreadable.isNotEmpty) {
      throw StateError('Reload unreadable settings before committing');
    }
    _busy = true;
    late EdsSettingChangeSet result;
    try {
      _validate(proposed);
      final changes = [
        for (final entry in proposed.entries)
          EdsSettingChange(
            entry.key,
            _item(entry.key).source.address,
            _raw[entry.key],
            entry.value,
          ),
      ];
      if (optimistic) _optimistic.addAll(proposed);
      _publish();
      await _transaction.commit(
        [
          for (final c in changes) EdsSettingWrite(c.address, c.newRaw),
        ],
        expected: {for (final c in changes) c.address: c.oldRaw},
      );
      for (final entry in proposed.entries) {
        _raw[entry.key] = entry.value;
        _drafts.remove(entry.key);
      }
      result = EdsSettingChangeSet(target, changes);
    } finally {
      _optimistic.clear();
      _busy = false;
      _publish();
    }
    if (!_disposed) _notifyCommitted(result);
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

  /// Atomically replaces the in-memory declaration after new reads succeed.
  Future<void> updatePage(
    EdsSettingPage next, {
    EdsSettingPageUpdatePolicy policy = EdsSettingPageUpdatePolicy.displayOnly,
  }) async {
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
    _busy = true;
    _publish();
    try {
      final items = <String, EdsSettingItem<Object>>{};
      final targets = <String, EdsCommitTarget?>{};
      final raw = <String, Object?>{};
      for (final section in next.sections) {
        for (final item in section.items) {
          if (item.source.address.isComputed) {
            throw ArgumentError('Async session requires stored sources');
          }
          items[item.id] = item;
          targets[item.id] = next.targetFor(section);
          raw[item.id] = plan.preserved.contains(item.id)
              ? _raw[item.id]
              : await store.readRaw(item.source.address);
          item.source.decode(raw[item.id]);
        }
      }
      _page = next;
      _items
        ..clear()
        ..addAll(items);
      _targets
        ..clear()
        ..addAll(targets);
      _raw
        ..clear()
        ..addAll(raw);
    } finally {
      _busy = false;
      _publish();
    }
  }

  Future<void> resolveConflict(
    String id,
    EdsSettingConflictResolution resolution,
  ) async {
    _guard();
    final item = _item(id);
    _busy = true;
    _publish();
    try {
      final latest = await store.readRaw(item.source.address);
      item.source.decode(latest);
      _raw[id] = latest;
      _unreadable.remove(id);
      if (resolution == EdsSettingConflictResolution.loadLatest ||
          (_drafts.containsKey(id) &&
              edsSameSettingValue(_drafts[id], latest))) {
        _drafts.remove(id);
      }
    } finally {
      _busy = false;
      _publish();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
