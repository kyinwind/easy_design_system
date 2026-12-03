import 'eds_setting_condition.dart';
import 'eds_setting_control.dart';
import 'eds_setting_source.dart';
import 'eds_setting_value.dart';

enum EdsCommitPolicy { immediate, stagedSection, stagedPage }

enum EdsSettingSectionStyle { plain, carded }

enum EdsSettingIssueSeverity { warning, blocking }

class EdsCommitTarget {
  const EdsCommitTarget.page() : sectionId = null;

  const EdsCommitTarget.section(this.sectionId);

  final String? sectionId;

  @override
  bool operator ==(Object other) =>
      other is EdsCommitTarget && other.sectionId == sectionId;

  @override
  int get hashCode => sectionId.hashCode;
}

class EdsSettingIssue {
  const EdsSettingIssue(
    this.message, {
    this.itemId,
    this.severity = EdsSettingIssueSeverity.blocking,
  });

  final String message;
  final String? itemId;
  final EdsSettingIssueSeverity severity;
}

/// Immutable effective-value snapshot passed to validators.
class EdsSettingDraftReading {
  EdsSettingDraftReading(Map<EdsSettingAddress, Object> values)
      : _values = Map.unmodifiable(values);

  final Map<EdsSettingAddress, Object> _values;

  T value<T extends Object>(EdsSettingKey<T> key) =>
      key.decode(_values[key.address]).value;

  T sourceValue<T extends Object>(EdsSettingSource<T> source) =>
      source.decode(_values[source.address]).value;
}

typedef EdsSettingValidator = List<EdsSettingIssue> Function(
  EdsSettingDraftReading draft,
);

/// A typed setting declaration with optional presentation metadata.
class EdsSettingItem<T extends Object> {
  const EdsSettingItem({
    required this.id,
    required this.title,
    required this.source,
    this.subtitle,
    this.control,
    this.visibility,
    this.isDisabled = false,
    this.validator,
  });

  final String id;
  final String title;
  final String? subtitle;
  final EdsSettingSource<T> source;
  final EdsSettingControl<T>? control;
  final EdsSettingVisibility? visibility;
  final bool isDisabled;
  final EdsSettingValidator? validator;
}

class EdsSettingSection {
  EdsSettingSection({
    required this.id,
    required List<EdsSettingItem<Object>> items,
    this.header,
    this.footer,
    this.style = EdsSettingSectionStyle.carded,
    this.commit,
    this.validator,
  }) : items = List.unmodifiable(items);

  final String id;
  final List<EdsSettingItem<Object>> items;
  final String? header;
  final String? footer;
  final EdsSettingSectionStyle style;
  final EdsCommitPolicy? commit;
  final EdsSettingValidator? validator;
}

class EdsSettingPage {
  EdsSettingPage({
    required this.id,
    required List<EdsSettingSection> sections,
    this.title,
    this.subtitle,
    this.commit = EdsCommitPolicy.immediate,
    this.validator,
    this.schemaVersion = 1,
  }) : sections = List.unmodifiable(sections) {
    _validate();
  }

  final String id;
  final String? title;
  final String? subtitle;
  final List<EdsSettingSection> sections;
  final EdsCommitPolicy commit;
  final EdsSettingValidator? validator;
  final int schemaVersion;

  Iterable<EdsSettingItem<Object>> get allItems =>
      sections.expand((section) => section.items);

  EdsCommitTarget? targetFor(EdsSettingSection section) {
    return switch (section.commit ?? commit) {
      EdsCommitPolicy.immediate => null,
      EdsCommitPolicy.stagedSection => EdsCommitTarget.section(section.id),
      EdsCommitPolicy.stagedPage => const EdsCommitTarget.page(),
    };
  }

  void _validate() {
    final sectionIds = <String>{};
    final itemIds = <String>{};
    final addresses = <EdsSettingAddress>{};
    final policies = <EdsCommitPolicy>{};
    if (id.trim().isEmpty) throw ArgumentError('Empty page ID');
    if (schemaVersion < 1) throw ArgumentError('Invalid schema version');
    for (final section in sections) {
      if (section.id.trim().isEmpty || !sectionIds.add(section.id)) {
        throw ArgumentError('Invalid or duplicate section ID');
      }
      policies.add(section.commit ?? commit);
      for (final item in section.items) {
        if (item.id.trim().isEmpty || !itemIds.add(item.id)) {
          throw ArgumentError('Invalid or duplicate item ID');
        }
        final defaultValue = item.source.defaultValue;
        if (defaultValue != null &&
            item.control?.acceptsType(defaultValue) == false) {
          throw ArgumentError('Control/source type mismatch: ${item.id}');
        }
        if (!addresses.add(item.source.address)) {
          throw ArgumentError('Duplicate address: ${item.source.address}');
        }
        if (targetFor(section) != null && item.source.address.isComputed) {
          throw ArgumentError('Computed settings must be immediate');
        }
      }
    }
    for (final item in allItems) {
      final visibility = item.visibility;
      if (visibility == null) continue;
      for (final address in visibility.condition.references) {
        if (!addresses.contains(address)) {
          throw ArgumentError('Undeclared condition address: $address');
        }
        final store = item.source.address.store;
        if (store != null && address.store != null && store != address.store) {
          throw ArgumentError('Condition crosses storage domains');
        }
      }
    }
    if (policies.contains(EdsCommitPolicy.stagedPage) &&
        policies.contains(EdsCommitPolicy.stagedSection)) {
      throw ArgumentError('Mixed page and section staged boundaries');
    }
  }
}
