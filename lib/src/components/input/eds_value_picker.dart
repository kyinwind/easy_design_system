import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../primitives/eds_font.dart';
import '../../theme/eds_theme_scope.dart';
import '../../widgets/eds_button.dart';
import '../action/eds_command_popover.dart';
import 'eds_value_picker_style.dart';
import 'eds_value_scale.dart';

/// Controlled numeric input. The host owns the value and receives changes.
class EdsValuePicker extends StatefulWidget {
  const EdsValuePicker({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.onChanged,
    this.suffix = '',
    this.precision,
    this.presets = const [],
    this.style = EdsValuePickerStyle.compact,
    this.rulerConfiguration = EdsRulerConfiguration.standard,
  });

  final double value;
  final double min;
  final double max;
  final double step;
  final ValueChanged<double>? onChanged;
  final String suffix;
  final int? precision;
  final List<double> presets;
  final EdsValuePickerStyle style;
  final EdsRulerConfiguration rulerConfiguration;

  @override
  State<EdsValuePicker> createState() => _EdsValuePickerState();
}

class _EdsValuePickerState extends State<EdsValuePicker> {
  bool _presented = false;
  bool _editing = false;
  bool _invalidDraft = false;
  final _draft = TextEditingController();
  double? _dragOrigin;
  double _dragDistance = 0;

  EdsValueScale get _scale => EdsValueScale(
        min: widget.min,
        max: widget.max,
        step: widget.step,
      );
  double get _current => _scale.normalized(widget.value);
  bool get _enabled => _scale.isValid && widget.onChanged != null;

  @override
  void didUpdateWidget(EdsValuePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled || widget.style != oldWidget.style) {
      _editing = false;
      _presented = false;
      _dragOrigin = null;
    }
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  String _format(double value) {
    final digits = widget.precision ?? _scale.precision;
    return value.toStringAsFixed(digits.clamp(0, 12));
  }

  String _display({bool unit = true}) {
    if (!_scale.isValid) return '—';
    final suffix = unit && widget.suffix.isNotEmpty ? ' ${widget.suffix}' : '';
    return '${_format(_current)}$suffix';
  }

  void _change(double value) {
    if (!_enabled || !value.isFinite) return;
    final next = _scale.normalized(value);
    if (next != _current) widget.onChanged?.call(next);
  }

  void _advance(int count) => _change(_scale.advanced(_current, count));

  void _startEdit() {
    if (!_enabled) return;
    _draft.text = _format(_current);
    setState(() {
      _editing = true;
      _invalidDraft = false;
    });
  }

  void _commit() {
    final value = double.tryParse(_draft.text.trim());
    if (value == null || !value.isFinite) {
      setState(() => _invalidDraft = true);
      return;
    }
    _change(value);
    setState(() => _editing = false);
  }

  Widget _drag(Widget child, {required double direction, double spacing = 12}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: !_enabled
          ? null
          : (_) {
              _dragOrigin = _current;
              _dragDistance = 0;
            },
      onHorizontalDragUpdate: !_enabled
          ? null
          : (event) {
              _dragDistance += event.delta.dx;
              final count = (_dragDistance * direction / spacing).round();
              _change(_scale.advanced(_dragOrigin ?? _current, count));
            },
      onHorizontalDragEnd: (_) => _dragOrigin = null,
      onHorizontalDragCancel: () => _dragOrigin = null,
      child: child,
    );
  }

  Widget _stepButton(bool increase) {
    final atBound = increase ? _current >= widget.max : _current <= widget.min;
    return EdsButton.styled(
      '',
      icon: increase ? Icons.add : Icons.remove,
      emphasis: EdsButtonEmphasis.plain,
      tone: EdsButtonTone.neutral,
      size: EdsButtonSize.small,
      semanticLabel: increase ? 'Increase' : 'Decrease',
      tooltip: increase ? 'Increase' : 'Decrease',
      action: _enabled && !atBound ? () => _advance(increase ? 1 : -1) : null,
    );
  }

  Widget _readout({bool unit = true}) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    if (_editing) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: TextField(
              controller: _draft,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                signed: true,
                decimal: true,
              ),
              onSubmitted: (_) => _commit(),
              decoration: InputDecoration(
                isDense: true,
                errorText: _invalidDraft ? 'Invalid number' : null,
              ),
            ),
          ),
          IconButton(
            onPressed: _commit,
            icon: const Icon(Icons.check),
            tooltip: 'Confirm',
          ),
          IconButton(
            onPressed: () => setState(() => _editing = false),
            icon: const Icon(Icons.close),
            tooltip: 'Cancel',
          ),
        ],
      );
    }
    return _drag(
      InkWell(
        onTap: _enabled ? _startEdit : null,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: tokens.spacing.xs),
          child: Text(
            _display(unit: unit),
            textAlign: TextAlign.center,
            style: tokens.typography.bodyStrong.copyWith(
              color: scheme.brandForeground,
            ),
          ),
        ),
      ),
      direction: 1,
    );
  }

  Widget _bound(bool upper) => Text(
        _scale.isValid ? _format(upper ? widget.max : widget.min) : '—',
        style: context.edsTokens.typography.caption,
      );

  Widget _bounds() => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [_bound(false), _bound(true)],
      );

  Widget _compact() {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    return Container(
      padding: EdgeInsets.all(tokens.spacing.xs),
      decoration: BoxDecoration(
        color: scheme.surfaceSunken,
        borderRadius: BorderRadius.circular(tokens.radius.sm),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _stepButton(false),
              Flexible(child: _readout()),
              _stepButton(true),
            ],
          ),
          SizedBox(
            height: 2,
            child: LinearProgressIndicator(
              value: _scale.fraction(_current),
              color: scheme.brandForeground,
              backgroundColor: scheme.borderDefault,
            ),
          ),
        ],
      ),
    );
  }

  Widget _ruler() {
    final config = widget.rulerConfiguration;
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    final header = config.showsValue ||
        config.showsStepButtons ||
        config.boundsPlacement == EdsRulerBoundsPlacement.top;
    return Container(
      padding: config.showsBackground
          ? EdgeInsets.all(tokens.spacing.sm)
          : EdgeInsets.zero,
      decoration: config.showsBackground
          ? BoxDecoration(
              color: scheme.surfaceSunken,
              borderRadius: BorderRadius.circular(tokens.radius.md),
            )
          : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: tokens.spacing.xs,
        children: [
          if (header)
            Row(
              children: [
                if (config.boundsPlacement == EdsRulerBoundsPlacement.top)
                  _bound(false),
                if (config.showsStepButtons) _stepButton(false),
                Expanded(
                  child: config.showsValue
                      ? _readout(unit: config.showsUnit)
                      : const SizedBox.shrink(),
                ),
                if (config.showsStepButtons) _stepButton(true),
                if (config.boundsPlacement == EdsRulerBoundsPlacement.top)
                  _bound(true),
              ],
            ),
          _ticks(config),
          if (config.boundsPlacement == EdsRulerBoundsPlacement.bottom)
            _bounds(),
          if (_scale.isValid && widget.presets.isNotEmpty)
            Wrap(
              spacing: tokens.spacing.xs,
              children: [
                for (final preset in widget.presets)
                  if (preset.isFinite &&
                      preset >= widget.min &&
                      preset <= widget.max)
                    EdsButton.styled(
                      '${_format(preset)}${widget.suffix}',
                      emphasis: _scale.normalized(preset) == _current
                          ? EdsButtonEmphasis.medium
                          : EdsButtonEmphasis.soft,
                      size: EdsButtonSize.small,
                      action: _enabled ? () => _change(preset) : null,
                    ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _ticks(EdsRulerConfiguration config) {
    final scheme = context.edsScheme;
    final tokens = context.edsTokens;
    Widget result = SizedBox(
      height: config.resolvedHeight,
      width: double.infinity,
      child: CustomPaint(
        painter: _TickPainter(
          scale: _scale,
          current: _current,
          config: config,
          color: scheme.foregroundSecondary,
          selectedColor: scheme.brandForeground,
          textStyle: tokens.typography.edsTextStyle(EdsFontRole.caption),
          scaler: MediaQuery.textScalerOf(context),
          format: _format,
          suffix: widget.suffix,
        ),
      ),
    );
    if (config.fadesEdges) {
      result = ShaderMask(
        shaderCallback: (bounds) => const LinearGradient(
          colors: [
            Colors.transparent,
            Colors.black,
            Colors.black,
            Colors.transparent
          ],
          stops: [0, .1, .9, 1],
        ).createShader(bounds),
        blendMode: BlendMode.dstIn,
        child: result,
      );
    }
    return _drag(
      result,
      direction: -1,
      spacing: config.resolvedSpacing,
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = switch (widget.style) {
      EdsValuePickerStyle.compact => _compact(),
      EdsValuePickerStyle.ruler => _ruler(),
      EdsValuePickerStyle.popover => EdsCommandPopover(
          _display(),
          isPresented: _presented,
          onChanged: (value) => setState(() {
            _presented = value;
            if (!value) _editing = false;
          }),
          enabled: _enabled,
          content: SizedBox(width: 300, child: _ruler()),
        ),
    };
    final canIncrease = _enabled && _current < widget.max;
    final canDecrease = _enabled && _current > widget.min;
    final suffix = widget.suffix.isEmpty ? '' : ' ${widget.suffix}';
    final next = _format(_scale.advanced(_current, 1)) + suffix;
    final previous = _format(_scale.advanced(_current, -1)) + suffix;
    return Semantics(
      label: 'Value',
      value: _display(),
      enabled: _enabled,
      increasedValue: canIncrease ? next : null,
      decreasedValue: canDecrease ? previous : null,
      onIncrease: canIncrease ? () => _advance(1) : null,
      onDecrease: canDecrease ? () => _advance(-1) : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.arrowRight): _StepIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowLeft): _StepIntent(-1),
        },
        actions: {
          _StepIntent: CallbackAction<_StepIntent>(
            onInvoke: (intent) {
              if (!_editing) _advance(intent.count);
              return null;
            },
          ),
        },
        child: content,
      ),
    );
  }
}

class _StepIntent extends Intent {
  const _StepIntent(this.count);

  final int count;
}

class _TickPainter extends CustomPainter {
  const _TickPainter({
    required this.scale,
    required this.current,
    required this.config,
    required this.color,
    required this.selectedColor,
    required this.textStyle,
    required this.scaler,
    required this.format,
    required this.suffix,
  });

  final EdsValueScale scale;
  final double current;
  final EdsRulerConfiguration config;
  final Color color;
  final Color selectedColor;
  final TextStyle textStyle;
  final TextScaler scaler;
  final String Function(double) format;
  final String suffix;

  @override
  void paint(Canvas canvas, Size size) {
    if (!scale.isValid || size.isEmpty) return;
    final center = size.width / 2;
    final spacing = config.resolvedSpacing;
    final labelHeight = config.showsTickLabels ? 19.0 : 2.0;
    final baseline = size.height - labelHeight;
    final ticks = scale.visibleTicks(
      current,
      radius: (center / spacing).ceil() + 2,
      majorInterval: config.resolvedMajorInterval,
    );
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (final tick in ticks) {
      final x = center + (tick.value - current) / scale.step * spacing;
      final selected = (tick.value - current).abs() < scale.step * 1e-8;
      final height = selected ? 28.0 : (tick.major ? 22.0 : 12.0);
      final length = height.clamp(0.0, baseline).toDouble();
      final paint = Paint()
        ..color = selected ? selectedColor : color
        ..strokeWidth = selected ? 3 : 1
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(x, baseline - length), Offset(x, baseline), paint);
      if (!config.showsTickLabels) continue;
      if (!tick.major && !(selected && !config.showsValue)) continue;
      if (!config.showsValue && !selected && (x - center).abs() < 36) {
        continue;
      }
      final unit = selected && !config.showsValue && config.showsUnit;
      final label = format(tick.value) + (unit ? ' $suffix' : '');
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: textStyle.copyWith(color: paint.color),
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      painter.paint(canvas, Offset(x - painter.width / 2, baseline + 2));
      painter.dispose();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TickPainter oldDelegate) => true;
}
