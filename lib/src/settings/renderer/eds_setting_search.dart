import '../model/eds_setting_declaration.dart';
import '../session/eds_setting_session_binding.dart';

/// Match visible item title, subtitle and enclosing section labels.
/// Intentionally does not search persisted values (which may be secrets).
List<EdsSettingItem<Object>> edsSearchSettingItems(
  EdsSettingSessionBinding session,
  String query,
) {
  final terms = query.toLowerCase().trim().split(RegExp(r'\s+'));
  final result = <EdsSettingItem<Object>>[];
  for (final section in session.page.sections) {
    for (final item in section.items) {
      if (!session.isVisible(item.id)) continue;
      final haystack = [
        section.header ?? '',
        section.footer ?? '',
        item.title,
        item.subtitle ?? '',
      ].join(' ').toLowerCase();
      if (terms.every(haystack.contains)) result.add(item);
    }
  }
  return List.unmodifiable(result);
}
