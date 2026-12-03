import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../primitives/eds_font.dart';
import '../../theme/eds_theme_scope.dart';
import 'eds_font_scale.dart';
import 'eds_font_zoom_controller.dart';

/// Flutter-native plain-text editor configuration.
@immutable
class EdsTextEditorConfiguration {
  const EdsTextEditorConfiguration({
    this.isEditable = true,
    this.textInsets = const EdgeInsets.all(8),
    this.fontFamilyName,
    this.scale = EdsFontScale.body,
  });

  final bool isEditable;
  final EdgeInsets textInsets;
  final String? fontFamilyName;
  final EdsFontScale scale;
}

/// Multi-line text editor with focus-scoped Command/Ctrl font zoom.
///
/// The caller owns the text controller, and optionally the focus and zoom
/// controllers. Zoom changes never assign TextEditingController.value.
/// External zoom changes are deferred visually during IME composition.
class EdsTextEditor extends StatefulWidget {
  const EdsTextEditor({
    super.key,
    required this.controller,
    this.zoomController,
    this.focusNode,
    this.configuration = const EdsTextEditorConfiguration(),
    this.onChanged,
    this.autofocus = false,
    this.minLines = 4,
    this.maxLines,
  })  : assert(minLines > 0),
        assert(maxLines == null || maxLines >= minLines);

  final TextEditingController controller;
  final EdsFontZoomController? zoomController;
  final FocusNode? focusNode;
  final EdsTextEditorConfiguration configuration;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final int minLines;
  final int? maxLines;

  @override
  State<EdsTextEditor> createState() => _EdsTextEditorState();
}

class _EdsTextEditorState extends State<EdsTextEditor> {
  late EdsFontZoomController _zoom;
  late double _displaySize;
  late FocusNode _focus;
  late bool _ownsZoom;
  late bool _ownsFocus;

  bool get _composing {
    final composing = widget.controller.value.composing;
    return composing.isValid && !composing.isCollapsed;
  }

  @override
  void initState() {
    super.initState();
    _attachZoom();
    _attachFocus();
    widget.controller.addListener(_syncSize);
    _displaySize = _zoom.fontSize;
  }

  void _attachZoom() {
    _ownsZoom = widget.zoomController == null;
    _zoom = widget.zoomController ??
        EdsFontZoomController(scale: widget.configuration.scale);
    _zoom.addListener(_syncSize);
  }

  void _attachFocus() {
    _ownsFocus = widget.focusNode == null;
    _focus = widget.focusNode ?? FocusNode();
  }

  void _detachZoom() {
    _zoom.removeListener(_syncSize);
    if (_ownsZoom) _zoom.dispose();
  }

  @override
  void didUpdateWidget(EdsTextEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncSize);
      widget.controller.addListener(_syncSize);
    }
    final scaleChanged = _ownsZoom &&
        oldWidget.configuration.scale != widget.configuration.scale;
    if (oldWidget.zoomController != widget.zoomController || scaleChanged) {
      _detachZoom();
      _attachZoom();
    }
    if (oldWidget.focusNode != widget.focusNode) {
      if (_ownsFocus) _focus.dispose();
      _attachFocus();
    }
    if (!_composing) _displaySize = _zoom.fontSize;
  }

  void _syncSize() {
    if (!mounted || _composing || _displaySize == _zoom.fontSize) return;
    setState(() => _displaySize = _zoom.fontSize);
  }

  void _zoomBy(int direction) {
    if (!_focus.hasFocus || _composing) return;
    if (direction > 0) {
      _zoom.increase();
    } else if (direction < 0) {
      _zoom.decrease();
    } else {
      _zoom.reset();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncSize);
    _detachZoom();
    if (_ownsFocus) _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    final platform = Theme.of(context).platform;
    final apple =
        platform == TargetPlatform.macOS || platform == TargetPlatform.iOS;
    final shortcuts = <ShortcutActivator, VoidCallback>{
      SingleActivator(LogicalKeyboardKey.equal, meta: apple, control: !apple):
          () => _zoomBy(1),
      SingleActivator(
        LogicalKeyboardKey.equal,
        meta: apple,
        control: !apple,
        shift: true,
      ): () => _zoomBy(1),
      SingleActivator(LogicalKeyboardKey.minus, meta: apple, control: !apple):
          () => _zoomBy(-1),
      SingleActivator(LogicalKeyboardKey.digit0, meta: apple, control: !apple):
          () => _zoomBy(0),
    };
    return CallbackShortcuts(
      bindings: shortcuts,
      child: TextField(
        controller: widget.controller,
        focusNode: _focus,
        autofocus: widget.autofocus,
        readOnly: !widget.configuration.isEditable,
        minLines: widget.minLines,
        maxLines: widget.maxLines,
        keyboardType: TextInputType.multiline,
        onChanged: widget.onChanged,
        style: tokens.typography.body.copyWith(
          fontSize: _displaySize,
          fontFamily: widget.configuration.fontFamilyName,
          color: scheme.foregroundPrimary,
        ),
        cursorColor: scheme.brandForeground,
        decoration: InputDecoration(
          isDense: true,
          contentPadding: widget.configuration.textInsets,
          filled: true,
          fillColor: scheme.surfaceSunken,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(tokens.radius.sm),
            borderSide: BorderSide(color: scheme.borderDefault),
          ),
        ),
      ),
    );
  }
}
