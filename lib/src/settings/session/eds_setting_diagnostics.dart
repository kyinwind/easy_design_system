import '../model/eds_setting_declaration.dart';
import '../model/eds_setting_value.dart';
import 'eds_setting_session_binding.dart';

enum EdsSettingDiagnosticKind {
  repairedValue,
  readFailed,
  crossBoundaryCondition,
  reconciliationRequired,
}

/// Redacted diagnostics: no stored values or raw backend error strings.
class EdsSettingDiagnostic {
  const EdsSettingDiagnostic(this.kind, {this.itemId});

  final EdsSettingDiagnosticKind kind;
  final String? itemId;
}

List<EdsSettingDiagnostic> edsSettingDiagnostics(
    EdsSettingSessionBinding session) {
  final result = <EdsSettingDiagnostic>[];
  final targets = <EdsSettingAddress, EdsCommitTarget?>{};
  for (final item in session.page.allItems) {
    targets[item.source.address] = session.targetFor(item.id);
  }
  for (final item in session.page.allItems) {
    if (session.unreadableItemIds.contains(item.id)) {
      result.add(EdsSettingDiagnostic(
        EdsSettingDiagnosticKind.readFailed,
        itemId: item.id,
      ));
    } else if (session.isLoaded &&
        session.originFor(item.id) == EdsSettingValueOrigin.repaired) {
      result.add(EdsSettingDiagnostic(
        EdsSettingDiagnosticKind.repairedValue,
        itemId: item.id,
      ));
    }
    final references = item.visibility?.condition.references ?? const {};
    final target = session.targetFor(item.id);
    if (references.any((address) {
      final referenced = targets[address];
      return referenced != null && target != referenced;
    })) {
      result.add(EdsSettingDiagnostic(
        EdsSettingDiagnosticKind.crossBoundaryCondition,
        itemId: item.id,
      ));
    }
  }
  if (session.needsReconciliation) {
    result.add(const EdsSettingDiagnostic(
      EdsSettingDiagnosticKind.reconciliationRequired,
    ));
  }
  return List.unmodifiable(result);
}
