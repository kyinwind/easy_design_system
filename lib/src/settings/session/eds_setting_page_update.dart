import '../model/eds_setting_declaration.dart';

enum EdsSettingPageUpdatePolicy { displayOnly, structural }

/// Shared validation for sync and async declaration replacement.
/// Dirty items must retain source, type, default and commit boundary.
class EdsSettingPageUpdatePlan {
  EdsSettingPageUpdatePlan({
    required EdsSettingPage previous,
    required EdsSettingPage next,
    required Set<String> dirtyIds,
    required EdsSettingPageUpdatePolicy policy,
  }) {
    if (previous.id != next.id ||
        previous.schemaVersion != next.schemaVersion) {
      throw ArgumentError('Page identity/schema cannot change in hot update');
    }
    final oldItems = {for (final item in previous.allItems) item.id: item};
    final oldSections = <String, String>{};
    final oldTargets = <String, EdsCommitTarget?>{};
    for (final section in previous.sections) {
      for (final item in section.items) {
        oldSections[item.id] = section.id;
        oldTargets[item.id] = previous.targetFor(section);
      }
    }
    for (final section in next.sections) {
      for (final item in section.items) {
        final old = oldItems[item.id];
        final compatible = old != null &&
            old.source.address == item.source.address &&
            old.source.runtimeType == item.source.runtimeType &&
            old.source.defaultValue == item.source.defaultValue &&
            (!item.source.address.isComputed ||
                identical(old.source, item.source));
        final sameBoundary = oldTargets[item.id] == next.targetFor(section);
        if (compatible && sameBoundary) preserved.add(item.id);
        if (dirtyIds.contains(item.id) && !preserved.contains(item.id)) {
          throw StateError('Dirty item cannot change source or boundary');
        }
        if (policy == EdsSettingPageUpdatePolicy.displayOnly &&
            (!preserved.contains(item.id) ||
                oldSections[item.id] != section.id ||
                old?.control.runtimeType != item.control.runtimeType)) {
          throw ArgumentError('Display-only update changes structure');
        }
      }
    }
    for (final id in dirtyIds) {
      if (!preserved.contains(id)) {
        throw StateError('Dirty item cannot be removed');
      }
    }
    if (policy == EdsSettingPageUpdatePolicy.displayOnly) {
      final oldSectionIds = previous.sections.map((s) => s.id).toList();
      final nextSectionIds = next.sections.map((s) => s.id).toList();
      if (oldSectionIds.join('\u0000') != nextSectionIds.join('\u0000') ||
          oldItems.length != preserved.length) {
        throw ArgumentError('Display-only update changes structure');
      }
      for (var i = 0; i < previous.sections.length; i++) {
        final old = previous.sections[i];
        final replacement = next.sections[i];
        if (previous.targetFor(old) != next.targetFor(replacement) ||
            old.items.map((item) => item.id).join('\u0000') !=
                replacement.items.map((item) => item.id).join('\u0000')) {
          throw ArgumentError('Display-only update changes ordering');
        }
      }
    }
  }

  final preserved = <String>{};
}
