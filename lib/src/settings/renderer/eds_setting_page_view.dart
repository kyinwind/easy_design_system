import 'package:flutter/material.dart';

import '../../../easy_design_system.dart';
import '../model/eds_setting_control.dart';
import '../model/eds_setting_declaration.dart';
import '../session/eds_setting_session.dart';

/// Renders a caller-owned session. Does not own navigation or persistence.
class EdsSettingPageView extends StatefulWidget {
  const EdsSettingPageView({
    super.key,
    required this.session,
    this.onError,
  });

  final EdsSettingSession session;
  final ValueChanged<Object>? onError;

  @override
  State<EdsSettingPageView> createState() => _EdsSettingPageViewState();
}

class _EdsSettingPageViewState extends State<EdsSettingPageView> {
  String? _error;
  int _revision = 0;

  EdsSettingSession get _session => widget.session;

  bool get _chinese =>
      Localizations.maybeLocaleOf(context)?.languageCode == 'zh';

  String _label(String english, String chinese) =>
      _chinese ? chinese : english;

  @override
  void didUpdateWidget(EdsSettingPageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      _error = null;
      _revision++;
    }
  }

  void _perform(VoidCallback operation) {
    try {
      operation();
      setState(() => _error = null);
    } catch (error) {
      setState(() {
        _revision++;
        _error = switch (error) {
          EdsSettingValidationFailure() =>
            error.issues.map((issue) => issue.message).join('\n'),
          EdsSettingConflict() =>
            _label('Settings changed externally.', '设置已被外部修改。'),
          EdsSettingApplyFailure() =>
            _label('Could not save settings.', '无法保存设置。'),
          _ => _label('Settings operation failed.', '设置操作失败。'),
        };
      });
      widget.onError?.call(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _session,
      builder: (context, child) {
        final page = _session.page;
        final tokens = context.edsTokens;
        final pageTarget = const EdsCommitTarget.page();
        final hasPageCommit = page.sections.any(
          (section) => page.targetFor(section) == pageTarget,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: tokens.spacing.md,
          children: [
            if (page.title != null) EdsPageTitle(page.title!),
            if (page.subtitle != null) EdsCaptionText(page.subtitle!),
            if (_error != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: TextStyle(color: context.edsScheme.dangerForeground),
                ),
              ),
            if (_session.needsReconciliation)
              EdsButton(
                _label('Reload and discard drafts', '重新读取并丢弃草稿'),
                role: EdsButtonRole.dangerSoft,
                action: () => _perform(
                  () => _session.reload(discardDrafts: true),
                ),
              ),
            for (final section in page.sections) _section(section),
            if (hasPageCommit) _commitBar(pageTarget),
          ],
        );
      },
    );
  }

  Widget _section(EdsSettingSection section) {
    final target = _session.page.targetFor(section);
    final tokens = context.edsTokens;
    return EdsGroup(
      section.header,
      style: section.style == EdsSettingSectionStyle.carded
          ? EdsGroupStyle.filled
          : EdsGroupStyle.plain,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: tokens.spacing.sm,
        children: [
          for (final item in section.items) _row(item),
          if (section.footer != null) EdsCaptionText(section.footer!),
          if (target != null && target.sectionId != null) _commitBar(target),
        ],
      ),
    );
  }

  Widget _row(EdsSettingItem<Object> item) {
    final value = _session.valueFor(item.id);
    final enabled = !item.isDisabled && !_session.needsReconciliation;
    final control = item.control;
    final editable = control is! EdsSettingDisplay;
    final canReset = enabled && editable && item.source.defaultValue != null;
    final tokens = context.edsTokens;
    final dirty = _session.dirtyItemIds.contains(item.id);
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: tokens.spacing.xxs,
      children: [
        Text(item.title, style: tokens.typography.bodyStrong),
        if (item.subtitle != null) EdsCaptionText(item.subtitle!),
        if (dirty) EdsCaptionText(_label('Unapplied', '未应用')),
      ],
    );
    final input = Semantics(
      label: item.title,
      child: _control(item, value, enabled),
    );
    final reset = EdsButton.styled(
      _label('Reset', '恢复默认'),
      key: ValueKey('reset-${item.id}'),
      emphasis: EdsButtonEmphasis.plain,
      tone: EdsButtonTone.neutral,
      size: EdsButtonSize.small,
      action: canReset ? () => _perform(() => _session.reset(item.id)) : null,
    );
    return LayoutBuilder(
      key: ValueKey(item.id),
      builder: (context, constraints) {
        if (constraints.maxWidth < 520) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: tokens.spacing.xs,
            children: [
              title,
              input,
              if (editable)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: reset,
                ),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: title),
            SizedBox(width: tokens.spacing.md),
            Flexible(child: input),
            if (editable) reset,
          ],
        );
      },
    );
  }

  Widget _control(EdsSettingItem<Object> item, Object value, bool enabled) {
    final control = item.control;
    void change(Object next) =>
        _perform(() => _session.setValueFor(item.id, next));
    if (control?.acceptsType(value) == false) {
      return Text(_label('Invalid control value', '控件值类型不匹配'));
    }
    if (control is EdsSettingDisplay) return Text(value.toString());
    if (control is EdsSettingChoice) {
      final options = control.options;
      final values = options.map<Object>((option) => option.value).toList();
      return EdsDropdown<Object>(
        value: values.contains(value) ? value : null,
        items: values,
        labelBuilder: (value) =>
            options.firstWhere((option) => option.value == value).label,
        hint: _label('Select', '请选择'),
        isExpanded: true,
        onChanged: enabled
            ? (next) {
                if (next != null) change(next);
              }
            : null,
      );
    }
    if (control is EdsSettingNumber && value is num) {
      return EdsValuePicker(
        value: value.toDouble(),
        min: control.min,
        max: control.max,
        step: control.step,
        suffix: control.suffix,
        style: control.style,
        rulerConfiguration: control.rulerConfiguration,
        onChanged: enabled ? (next) => change(control.convert(next)) : null,
      );
    }
    if (value is bool) {
      return EdsToggle(
        isOn: value,
        label: '',
        onChanged: enabled ? change : null,
      );
    }
    if (value is String) {
      final textControl = control is EdsSettingTextField ? control : null;
      return _SettingTextInput(
        key: ValueKey('${item.id}-$_revision'),
        value: value,
        enabled: enabled,
        hint: textControl?.hint,
        obscureText: textControl?.obscureText ?? false,
        onChanged: change,
      );
    }
    return Text(value.toString());
  }

  Widget _commitBar(EdsCommitTarget target) {
    final dirty = _session.isDirtyFor(target);
    final enabled = dirty && !_session.needsReconciliation;
    return EdsActionBar([
      EdsActionItem(
        kind: EdsActionKind.cancel,
        title: _label('Revert', '撤销'),
        enabled: enabled,
        action: () => _perform(() => _session.revert(target)),
      ),
      EdsActionItem(
        kind: EdsActionKind.save,
        title: _label('Apply', '应用'),
        enabled: enabled,
        action: () => _perform(() => _session.apply(target)),
      ),
    ]);
  }
}

class _SettingTextInput extends StatefulWidget {
  const _SettingTextInput({
    super.key,
    required this.value,
    required this.enabled,
    required this.onChanged,
    this.hint,
    this.obscureText = false,
  });

  final String value;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final String? hint;
  final bool obscureText;

  @override
  State<_SettingTextInput> createState() => _SettingTextInputState();
}

class _SettingTextInputState extends State<_SettingTextInput> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(_SettingTextInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text && oldWidget.value != widget.value) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EdsTextField(
        controller: _controller,
        enabled: widget.enabled,
        hint: widget.hint,
        obscureText: widget.obscureText,
        onChanged: widget.onChanged,
      );
}
