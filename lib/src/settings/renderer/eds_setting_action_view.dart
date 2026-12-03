import 'package:flutter/material.dart';

import '../../../easy_design_system.dart';
import '../session/eds_setting_action.dart';

/// Standalone action row. Hosts own the controller and can embed it in a
/// custom SettingKit row or any other page.
class EdsSettingActionView extends StatefulWidget {
  const EdsSettingActionView({
    super.key,
    required this.controller,
    required this.title,
    this.enabled = true,
  });

  final EdsSettingActionController controller;
  final String title;
  final bool enabled;

  @override
  State<EdsSettingActionView> createState() => _EdsSettingActionViewState();
}

class _EdsSettingActionViewState extends State<EdsSettingActionView> {
  String _label(String en, String zh) =>
      Localizations.maybeLocaleOf(context)?.languageCode == 'zh' ? zh : en;

  Future<bool> _confirm(EdsSettingConfirmation confirmation) async {
    if (!mounted) return false;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(confirmation.title),
            content: confirmation.message == null
                ? null
                : Text(confirmation.message!),
            actions: [
              EdsButton(
                _label('Cancel', '取消'),
                action: () => Navigator.of(context).pop(false),
              ),
              EdsButton(
                confirmation.confirmTitle,
                role: confirmation.isDestructive
                    ? EdsButtonRole.danger
                    : EdsButtonRole.primary,
                action: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  void dispose() {
    widget.controller.onDisappear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, child) {
        final message = switch (controller.phase) {
          EdsSettingActionPhase.idle => '',
          EdsSettingActionPhase.preparing => _label('Preparing', '正在准备'),
          EdsSettingActionPhase.awaitingConfirmation =>
            _label('Awaiting confirmation', '等待确认'),
          EdsSettingActionPhase.running =>
            _label('Running', '正在执行'),
          EdsSettingActionPhase.succeeded => _label('Completed', '已完成'),
          EdsSettingActionPhase.failed => _label('Failed', '执行失败'),
          EdsSettingActionPhase.cancelled => _label('Cancelled', '已取消'),
        };
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.edsTokens.spacing.xs,
          children: [
            EdsButton(
              widget.title,
              action: widget.enabled && !controller.isBusy
                  ? () => controller.execute(confirm: _confirm)
                  : null,
            ),
            if (controller.phase == EdsSettingActionPhase.running)
              EdsProgressStatusBar(
                message,
                fractionCompleted: controller.progress,
              )
            else if (message.isNotEmpty)
              EdsCaptionText(message),
            if (controller.isBusy)
              EdsButton(
                _label('Cancel', '取消'),
                action: controller.cancellationRequested
                    ? null
                    : controller.cancel,
              ),
          ],
        );
      },
    );
  }
}
