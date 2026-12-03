import 'package:easy_design_system/easy_design_system.dart';
import 'package:flutter/material.dart';

class EdsButtonShowcase extends StatelessWidget {
  const EdsButtonShowcase({super.key, this.embedsScrollView = true});

  final bool embedsScrollView;

  @override
  Widget build(BuildContext context) {
    if (embedsScrollView) {
      return SingleChildScrollView(child: _content(context));
    }
    return _content(context);
  }

  Widget _content(BuildContext context) {
    final tokens = context.edsTokens;
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: EdgeInsets.all(tokens.spacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: tokens.spacing.xxl,
          children: <Widget>[
            _header(context),
            _presetSection(context),
            _emphasisToneMatrix(context),
            _sizeSection(context),
            _doneVsBadgeSection(context),
            _aliasEquivalenceSection(context),
            _newCapabilitySection(context),
            const _CommandControlsShowcase(),
            const _ActionBarShowcase(),
            const _NavigationProgressShowcase(),
            const _CircularProgressShowcase(),
            const _ValuePickerShowcase(),
            const _TextEditorShowcase(),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: tokens.spacing.xs,
      children: <Widget>[
        Text(
          '按钮三维模型',
          style: tokens.typography.bodyStrong.copyWith(
            color: scheme.foregroundPrimary,
          ),
        ),
        Text(
          '底层实现由 emphasis × tone × size 三个正交维度驱动；'
          'Role 是一张预设别名表，两者汇入同一份渲染实现。',
          style: tokens.typography.caption.copyWith(
            color: scheme.foregroundSecondary,
          ),
        ),
      ],
    );
  }

  Widget _section(
    BuildContext context,
    String title,
    String? subtitle,
    Widget content,
  ) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(tokens.spacing.lg),
      decoration: BoxDecoration(
        color: scheme.surfaceRaised,
        borderRadius: BorderRadius.circular(tokens.radius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: tokens.spacing.sm,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: tokens.spacing.xxs,
            children: <Widget>[
              Text(
                title,
                style: tokens.typography.bodyStrong.copyWith(
                  color: scheme.foregroundPrimary,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: tokens.typography.caption.copyWith(
                    color: scheme.foregroundSecondary,
                  ),
                ),
            ],
          ),
          content,
        ],
      ),
    );
  }

  Widget _presetSection(BuildContext context) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    return _section(
      context,
      '预设入口 · Role',
      '一个角色 = 一组固定的三维组合。原有调用方式保留；normal 灰底层级已同步 Swift。',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: tokens.spacing.sm,
        children: <Widget>[
          Wrap(
            spacing: tokens.spacing.sm,
            runSpacing: tokens.spacing.sm,
            children: <Widget>[
              EdsButton('主要操作', action: () {}),
              EdsButton('次要操作', role: EdsButtonRole.secondary, action: () {}),
              EdsButton('轻量操作', role: EdsButtonRole.soft, action: () {}),
              EdsButton('危险操作', role: EdsButtonRole.danger, action: () {}),
              EdsButton('轻量危险', role: EdsButtonRole.dangerSoft, action: () {}),
              EdsButton('常规灰底', role: EdsButtonRole.normal, action: () {}),
              EdsButton('已完成', role: EdsButtonRole.done, action: () {}),
              EdsButton('零参数默认', action: () {}),
            ],
          ),
          Text(
            '最后一个未指定 role，走默认 .primary。'
            '这行能编译即证明三维初始化未产生重载歧义。',
            style: tokens.typography.caption.copyWith(
              color: scheme.foregroundTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emphasisToneMatrix(BuildContext context) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    const labelWidth = 64.0;
    const columnWidth = 96.0;
    return _section(
      context,
      '组合矩阵 · Emphasis × Tone',
      '改造前 4 种按钮只覆盖其中 4 格，其余格子旧模型无法表达。',
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: tokens.spacing.md,
          children: <Widget>[
            Row(
              children: <Widget>[
                const SizedBox(width: labelWidth),
                for (final tone in EdsButtonTone.values)
                  SizedBox(
                    width: columnWidth,
                    child: Text(
                      tone.name,
                      style: tokens.typography.caption.copyWith(
                        color: scheme.foregroundSecondary,
                      ),
                    ),
                  ),
              ],
            ),
            for (final emphasis in EdsButtonEmphasis.values)
              Row(
                children: <Widget>[
                  SizedBox(
                    width: labelWidth,
                    child: Text(
                      emphasis.name,
                      style: tokens.typography.caption.copyWith(
                        color: scheme.foregroundSecondary,
                      ),
                    ),
                  ),
                  for (final tone in EdsButtonTone.values)
                    SizedBox(
                      width: columnWidth,
                      child: EdsButton.styled(
                        '按钮',
                        emphasis: emphasis,
                        tone: tone,
                        action: () {},
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _sizeSection(BuildContext context) {
    final tokens = context.edsTokens;
    return _section(
      context,
      '尺寸档位 · Size',
      'regular 读取 controlSize.buttonHeight，与改造前完全一致；'
          '触屏档案下会自动放大到最小触控目标。',
      Wrap(
        spacing: tokens.spacing.md,
        runSpacing: tokens.spacing.md,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          for (final size in EdsButtonSize.values)
            EdsButton.styled(
              size.name,
              emphasis: EdsButtonEmphasis.filled,
              size: size,
              action: () {},
            ),
        ],
      ),
    );
  }

  Widget _doneVsBadgeSection(BuildContext context) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    Widget caption(String text) => Text(
          text,
          style: tokens.typography.caption
              .copyWith(color: scheme.foregroundSecondary),
        );
    Widget column(String label, Widget child) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: tokens.spacing.xs,
          children: <Widget>[caption(label), child],
        );
    return _section(
      context,
      '可点击性验收 · .done vs EDSBadge',
      '按钮是实心绿 + ✓ + 34pt 高；徽章是浅绿胶囊且无交互。'
          '体量与色彩双重区分，不应再有误判。',
      Wrap(
        spacing: tokens.spacing.xxl,
        runSpacing: tokens.spacing.md,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: <Widget>[
          column(
            '按钮 · 可点击',
            EdsButton('已完成', role: EdsButtonRole.done, action: () {}),
          ),
          column(
            '徽章 · 不可点击',
            const EdsBadge('已完成', style: EdsBadgeStyle.success),
          ),
          column(
            '按钮 · 无图标对照',
            EdsButton.styled(
              '已完成',
              emphasis: EdsButtonEmphasis.filled,
              tone: EdsButtonTone.success,
              action: () {},
            ),
          ),
        ],
      ),
    );
  }

  Widget _aliasEquivalenceSection(BuildContext context) {
    final tokens = context.edsTokens;
    return _section(
      context,
      '别名等价性 · Role ↔ 三维',
      '每一行左右两侧应逐像素一致，用来证明别名表只是快捷方式，不是另一套实现。',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: tokens.spacing.md,
        children: <Widget>[
          _equivalenceRow(
            context,
            'primary',
            EdsButton('确定', action: () {}),
            EdsButton.styled(
              '确定',
              emphasis: EdsButtonEmphasis.filled,
              tone: EdsButtonTone.brand,
              size: EdsButtonSize.regular,
              action: () {},
            ),
          ),
          _equivalenceRow(
            context,
            'secondary',
            EdsButton('取消', role: EdsButtonRole.secondary, action: () {}),
            EdsButton.styled(
              '取消',
              emphasis: EdsButtonEmphasis.medium,
              tone: EdsButtonTone.brand,
              size: EdsButtonSize.regular,
              action: () {},
            ),
          ),
          _equivalenceRow(
            context,
            'soft',
            EdsButton('管理', role: EdsButtonRole.soft, action: () {}),
            EdsButton.styled(
              '管理',
              emphasis: EdsButtonEmphasis.soft,
              tone: EdsButtonTone.brand,
              size: EdsButtonSize.regular,
              action: () {},
            ),
          ),
          _equivalenceRow(
            context,
            'danger',
            EdsButton('删除', role: EdsButtonRole.danger, action: () {}),
            EdsButton.styled(
              '删除',
              emphasis: EdsButtonEmphasis.filled,
              tone: EdsButtonTone.danger,
              size: EdsButtonSize.regular,
              action: () {},
            ),
          ),
          _equivalenceRow(
            context,
            'done',
            EdsButton('已完成', role: EdsButtonRole.done, action: () {}),
            EdsButton.styled(
              '已完成',
              emphasis: EdsButtonEmphasis.filled,
              tone: EdsButtonTone.success,
              size: EdsButtonSize.regular,
              icon: Icons.check,
              action: () {},
            ),
          ),
        ],
      ),
    );
  }

  Widget _equivalenceRow(
    BuildContext context,
    String label,
    Widget lhs,
    Widget rhs,
  ) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    return Row(
      spacing: tokens.spacing.lg,
      children: <Widget>[
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: tokens.typography.caption.copyWith(
              color: scheme.foregroundSecondary,
            ),
          ),
        ),
        lhs,
        rhs,
      ],
    );
  }

  Widget _newCapabilitySection(BuildContext context) {
    final tokens = context.edsTokens;
    return _section(
      context,
      '改造解锁的典型场景',
      '这些组合在旧的一维模型里无解——不是设计上不需要，是模型说不出。',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: tokens.spacing.md,
        children: <Widget>[
          _capabilityRow(
            context,
            '对话框「忽略并删除」',
            '次要但危险，不抢主操作视觉',
            EdsButton.styled(
              '忽略并删除',
              emphasis: EdsButtonEmphasis.soft,
              tone: EdsButtonTone.danger,
              action: () {},
            ),
          ),
          _capabilityRow(
            context,
            '卡片「更多」',
            '纯文字，最轻一档',
            EdsButton.styled(
              '更多',
              emphasis: EdsButtonEmphasis.plain,
              tone: EdsButtonTone.brand,
              icon: Icons.more_horiz,
              action: () {},
            ),
          ),
          _capabilityRow(
            context,
            '工具栏密集操作',
            '28pt 小尺寸',
            EdsButton.styled(
              '刷新',
              emphasis: EdsButtonEmphasis.outline,
              tone: EdsButtonTone.brand,
              size: EdsButtonSize.small,
              action: () {},
            ),
          ),
          _capabilityRow(
            context,
            '主行动区 CTA',
            '44pt 大尺寸',
            EdsButton.styled(
              '开始处理',
              emphasis: EdsButtonEmphasis.filled,
              tone: EdsButtonTone.brand,
              size: EdsButtonSize.large,
              action: () {},
            ),
          ),
          _capabilityRow(
            context,
            '中性次要操作',
            '灰色实心，不抢主题色',
            EdsButton.styled(
              '跳过',
              emphasis: EdsButtonEmphasis.filled,
              tone: EdsButtonTone.neutral,
              action: () {},
            ),
          ),
        ],
      ),
    );
  }

  Widget _capabilityRow(
    BuildContext context,
    String title,
    String note,
    Widget action,
  ) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    return Wrap(
      spacing: tokens.spacing.lg,
      runSpacing: tokens.spacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        SizedBox(
          width: 220,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: tokens.spacing.xxs,
            children: <Widget>[
              Text(
                title,
                style: tokens.typography.caption.copyWith(
                  color: scheme.foregroundPrimary,
                ),
              ),
              Text(
                note,
                style: tokens.typography.caption.copyWith(
                  color: scheme.foregroundTertiary,
                ),
              ),
            ],
          ),
        ),
        action,
      ],
    );
  }
}

class _CommandControlsShowcase extends StatefulWidget {
  const _CommandControlsShowcase();

  @override
  State<_CommandControlsShowcase> createState() =>
      _CommandControlsShowcaseState();
}

class _CommandControlsShowcaseState extends State<_CommandControlsShowcase> {
  bool _presented = false;
  String _status = '未操作';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: context.edsTokens.spacing.sm,
      children: [
        const Text('命令组合 · Command Controls'),
        EdsCommandGroup(
          children: [
            EdsButton('编辑', action: () => setState(() => _status = '编辑')),
            EdsButton(
              '删除',
              role: EdsButtonRole.dangerSoft,
              action: () => setState(() => _status = '删除'),
            ),
          ],
        ),
        EdsSplitButton<String>(
          '导出',
          items: const [
            EdsMenuItem(value: 'PDF', label: 'PDF'),
            EdsMenuItem(value: 'PNG', label: 'PNG'),
          ],
          action: () => setState(() => _status = '默认导出'),
          onSelected: (value) => setState(() => _status = value),
        ),
        EdsCommandPopover(
          '页面操作',
          isPresented: _presented,
          onChanged: (value) => setState(() => _presented = value),
          content: EdsButton(
            '完成',
            action: () => setState(() {
              _status = '完成';
              _presented = false;
            }),
          ),
        ),
        Text(_status),
      ],
    );
  }
}

class _ActionBarShowcase extends StatefulWidget {
  const _ActionBarShowcase();

  @override
  State<_ActionBarShowcase> createState() => _ActionBarShowcaseState();
}

class _ActionBarShowcaseState extends State<_ActionBarShowcase> {
  String _status = '未操作';

  @override
  Widget build(BuildContext context) {
    final items = [
      EdsActionItem(
        kind: EdsActionKind.add,
        title: '新增',
        shortcut: EdsActionShortcut.commandN,
        action: () => setState(() => _status = '新增'),
      ),
      EdsActionItem(
        kind: EdsActionKind.delete,
        title: '删除',
        action: () => setState(() => _status = '删除'),
      ),
      EdsActionItem(
        kind: EdsActionKind.save,
        title: '保存',
        shortcut: EdsActionShortcut.commandS,
        action: () => setState(() => _status = '保存'),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: context.edsTokens.spacing.sm,
      children: [
        const Text('命令编排 · ActionBar'),
        for (final layout in EdsActionBarLayoutStyle.values) ...[
          Text(layout.name),
          EdsActionBar(items, layoutStyle: layout),
        ],
        Text(_status),
      ],
    );
  }
}

class _NavigationProgressShowcase extends StatefulWidget {
  const _NavigationProgressShowcase();

  @override
  State<_NavigationProgressShowcase> createState() =>
      _NavigationProgressShowcaseState();
}

class _NavigationProgressShowcaseState
    extends State<_NavigationProgressShowcase> {
  int _current = 2;
  double _progress = 0.5;
  bool _indeterminate = false;

  @override
  Widget build(BuildContext context) {
    const titles = ['首页', '项目', '编辑'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: context.edsTokens.spacing.sm,
      children: [
        const Text('导航与状态进度 · Navigation & Progress'),
        EdsBreadcrumb(
          items: [
            for (var i = 0; i <= _current; i++)
              EdsBreadcrumbItem(
                id: 'page-$i',
                title: titles[i],
                icon: i == 0 ? Icons.home_outlined : null,
                isCurrent: i == _current,
                action: () => setState(() => _current = i),
              ),
          ],
        ),
        EdsButton('重置路径', action: () => setState(() => _current = 2)),
        EdsProgressStatusBar(
          _indeterminate ? '正在准备' : '处理中 ${(_progress * 100).round()}%',
          fractionCompleted: _indeterminate ? null : _progress,
        ),
        Slider(
          value: _progress,
          onChanged: (value) => setState(() => _progress = value),
        ),
        Row(
          children: [
            const Text('不确定进度'),
            Switch(
              value: _indeterminate,
              onChanged: (value) => setState(() => _indeterminate = value),
            ),
          ],
        ),
      ],
    );
  }
}

class _CircularProgressShowcase extends StatefulWidget {
  const _CircularProgressShowcase();

  @override
  State<_CircularProgressShowcase> createState() =>
      _CircularProgressShowcaseState();
}

class _CircularProgressShowcaseState extends State<_CircularProgressShowcase> {
  double _progress = 0.42;
  EdsProgressButtonState _state = EdsProgressButtonState.idle;
  EdsProgressValuePlacement _placement = EdsProgressValuePlacement.center;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: context.edsTokens.spacing.sm,
      children: [
        const Text('圆环进度 · Circular Progress'),
        Wrap(
          spacing: context.edsTokens.spacing.lg,
          children: [
            EdsCircularProgress(progress: _progress),
            EdsCircularProgressButton(
              progress: _progress,
              state: _state,
              valuePlacement: _placement,
              action: () => setState(() {
                _state = _state == EdsProgressButtonState.running
                    ? EdsProgressButtonState.paused
                    : EdsProgressButtonState.running;
              }),
            ),
          ],
        ),
        Slider(
          value: _progress,
          onChanged: (value) => setState(() => _progress = value),
        ),
        Wrap(
          spacing: context.edsTokens.spacing.xs,
          children: [
            for (final state in EdsProgressButtonState.values)
              EdsButton(state.name,
                  action: () => setState(() => _state = state)),
          ],
        ),
        Wrap(
          spacing: context.edsTokens.spacing.xs,
          children: [
            for (final placement in EdsProgressValuePlacement.values)
              EdsButton(
                placement.name,
                action: () => setState(() => _placement = placement),
              ),
          ],
        ),
      ],
    );
  }
}

class _ValuePickerShowcase extends StatefulWidget {
  const _ValuePickerShowcase();

  @override
  State<_ValuePickerShowcase> createState() => _ValuePickerShowcaseState();
}

class _ValuePickerShowcaseState extends State<_ValuePickerShowcase> {
  double _value = 300;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: context.edsTokens.spacing.sm,
      children: [
        const Text('数值与时间选择 · Value Picker'),
        for (final style in EdsValuePickerStyle.values) ...[
          Text(style.name),
          EdsDurationPicker(
            value: _value,
            min: 100,
            max: 500,
            step: 10,
            style: style,
            onChanged: (value) => setState(() => _value = value),
          ),
        ],
        for (final config in [
          EdsRulerConfiguration.compact,
          EdsRulerConfiguration.minimal,
        ])
          EdsDurationPicker(
            value: _value,
            min: 100,
            max: 500,
            step: 10,
            style: EdsValuePickerStyle.ruler,
            rulerConfiguration: config,
            presets: const [100, 300, 500],
            onChanged: (value) => setState(() => _value = value),
          ),
      ],
    );
  }
}

class _TextEditorShowcase extends StatefulWidget {
  const _TextEditorShowcase();

  @override
  State<_TextEditorShowcase> createState() => _TextEditorShowcaseState();
}

class _TextEditorShowcaseState extends State<_TextEditorShowcase> {
  final _text = TextEditingController(text: '可缩放的多行文本编辑器');
  final _zoom = EdsFontZoomController();

  @override
  void dispose() {
    _text.dispose();
    _zoom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: context.edsTokens.spacing.sm,
      children: [
        const Text('可缩放文本编辑器 · Text Editor'),
        ListenableBuilder(
          listenable: _zoom,
          builder: (context, child) => EdsCommandGroup(
            children: [
              EdsButton('缩小', action: _zoom.decrease),
              Text('${_zoom.fontSize.toStringAsFixed(0)} pt'),
              EdsButton('放大', action: _zoom.increase),
              EdsButton('重置', action: _zoom.reset),
            ],
          ),
        ),
        EdsTextEditor(
          controller: _text,
          zoomController: _zoom,
          maxLines: 8,
        ),
      ],
    );
  }
}
