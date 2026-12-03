import 'package:flutter/material.dart';

import '../../theme/eds_theme_scope.dart';
import '../../widgets/eds_button.dart';

const _defaultAppearance = EdsButtonAppearance(
  emphasis: EdsButtonEmphasis.soft,
);

/// Controlled, anchored surface for a named group of commands.
///
/// The host owns [isPresented] and must update it in [onChanged].
/// Closing via Escape or an outside click also notifies the host.
class EdsCommandPopover extends StatefulWidget {
  const EdsCommandPopover(
    this.title, {
    super.key,
    required this.isPresented,
    required this.onChanged,
    required this.content,
    this.icon,
    this.enabled = true,
    this.appearance = _defaultAppearance,
  });

  final String title;
  final bool isPresented;
  final ValueChanged<bool> onChanged;
  final Widget content;
  final IconData? icon;
  final bool enabled;
  final EdsButtonAppearance appearance;

  @override
  State<EdsCommandPopover> createState() => _EdsCommandPopoverState();
}

class _EdsCommandPopoverState extends State<EdsCommandPopover> {
  final MenuController _menu = MenuController();
  final FocusNode _anchorFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _scheduleSync();
  }

  @override
  void didUpdateWidget(EdsCommandPopover oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleSync();
  }

  void _scheduleSync() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final shouldOpen = widget.enabled && widget.isPresented;
      if (shouldOpen && !_menu.isOpen) {
        _anchorFocus.requestFocus();
        _menu.open();
      } else if (!shouldOpen && _menu.isOpen) {
        _menu.close();
      }
    });
  }

  @override
  void dispose() {
    _anchorFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    final availableWidth = MediaQuery.sizeOf(context).width - 48;
    final maxWidth = availableWidth.clamp(0.0, 360.0).toDouble();
    return MenuAnchor(
      controller: _menu,
      childFocusNode: _anchorFocus,
      onClose: () {
        if (mounted && widget.isPresented && widget.enabled) {
          widget.onChanged(false);
        }
      },
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(scheme.surfaceOverlay),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        padding: WidgetStatePropertyAll(EdgeInsets.all(tokens.spacing.sm)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radius.md),
            side: BorderSide(
              color: scheme.borderDefault,
              width: tokens.stroke.hairline,
            ),
          ),
        ),
      ),
      menuChildren: [
        EdsThemeScope(
          theme: context.edsThemeData,
          brightness: context.edsBrightness,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: widget.content,
          ),
        ),
      ],
      builder: (context, controller, child) => EdsButton.styled(
        widget.title,
        icon: widget.icon ?? Icons.keyboard_arrow_down,
        emphasis: widget.appearance.emphasis,
        tone: widget.appearance.tone,
        size: widget.appearance.size,
        focusNode: _anchorFocus,
        action: widget.enabled
            ? () => widget.onChanged(!widget.isPresented)
            : null,
      ),
    );
  }
}
