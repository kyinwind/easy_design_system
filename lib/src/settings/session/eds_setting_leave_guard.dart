import '../model/eds_setting_declaration.dart';
import 'eds_setting_session_binding.dart';

enum EdsSettingLeaveDecision { stay, keepDrafts, discardDrafts, apply }

/// Host-driven navigation policy; never pops a route itself.
/// Applying multiple section targets is sequential, not a page transaction.
Future<bool> edsCanLeaveSettings(
  EdsSettingSessionBinding session,
  EdsSettingLeaveDecision decision,
) async {
  if (session.isBusy || session.needsReconciliation) return false;
  if (!session.isDirty) return true;
  if (decision == EdsSettingLeaveDecision.stay) return false;
  if (decision == EdsSettingLeaveDecision.keepDrafts) return true;

  final targets = session.dirtyItemIds
      .map(session.targetFor)
      .whereType<EdsCommitTarget>()
      .toSet();
  for (final target in targets) {
    if (decision == EdsSettingLeaveDecision.apply) {
      await session.apply(target);
    } else {
      await session.revert(target);
    }
  }
  return !session.isDirty;
}
