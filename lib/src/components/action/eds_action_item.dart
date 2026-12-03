import 'package:flutter/material.dart';

import '../../widgets/eds_button.dart';
import 'eds_action_shortcut.dart';

enum EdsActionKind { add, edit, delete, save, cancel, custom }

/// Declarative command; callbacks and business state belong to the host.
@immutable
class EdsActionItem {
  const EdsActionItem({
    required this.kind,
    required this.action,
    this.id,
    this.title,
    this.icon,
    this.role,
    this.emphasis,
    this.tone,
    this.size,
    this.enabled = true,
    this.shortcut,
  }) : assert(kind != EdsActionKind.custom || title != null);

  final EdsActionKind kind;
  final VoidCallback action;
  final Object? id;
  final String? title;
  final IconData? icon;
  final EdsButtonRole? role;
  final EdsButtonEmphasis? emphasis;
  final EdsButtonTone? tone;
  final EdsButtonSize? size;
  final bool enabled;
  final EdsActionShortcut? shortcut;

  String resolvedTitle(Locale locale) {
    if (title != null) return title!;
    final chinese = locale.languageCode == 'zh';
    return switch (kind) {
      EdsActionKind.add => chinese ? '新增' : 'Add',
      EdsActionKind.edit => chinese ? '编辑' : 'Edit',
      EdsActionKind.delete => chinese ? '删除' : 'Delete',
      EdsActionKind.save => chinese ? '保存' : 'Save',
      EdsActionKind.cancel => chinese ? '取消' : 'Cancel',
      EdsActionKind.custom => '',
    };
  }

  IconData? get resolvedIcon =>
      icon ??
      switch (kind) {
        EdsActionKind.add => Icons.add,
        EdsActionKind.edit => Icons.edit_outlined,
        EdsActionKind.delete => Icons.delete_outline,
        EdsActionKind.save => Icons.save_outlined,
        EdsActionKind.cancel => Icons.close,
        EdsActionKind.custom => role?.defaultIcon,
      };

  EdsButtonRole get resolvedRole =>
      role ??
      switch (kind) {
        EdsActionKind.add => EdsButtonRole.secondary,
        EdsActionKind.edit => EdsButtonRole.normal,
        EdsActionKind.delete => EdsButtonRole.danger,
        EdsActionKind.save => EdsButtonRole.primary,
        EdsActionKind.cancel => EdsButtonRole.normal,
        EdsActionKind.custom => EdsButtonRole.secondary,
      };

  EdsButtonAppearance resolvedAppearance(EdsButtonSize defaultSize) {
    final base = resolvedRole.appearance;
    return EdsButtonAppearance(
      emphasis: emphasis ?? base.emphasis,
      tone: tone ?? base.tone,
      size: size ?? defaultSize,
    );
  }
}
