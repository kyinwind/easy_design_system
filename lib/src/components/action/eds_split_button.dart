import 'package:flutter/material.dart';

import '../../primitives/eds_font.dart';
import '../../theme/eds_theme_scope.dart';
import '../../widgets/eds_button.dart';
import '../../widgets/eds_menu.dart';
import 'eds_command_group.dart';

/// A primary action and an independently enabled menu of alternatives.
class EdsSplitButton<T> extends StatefulWidget {
  EdsSplitButton(
    this.title, {
    super.key,
    required this.items,
    this.action,
    this.onSelected,
    this.icon,
    this.menuAccessibilityLabel = 'More actions',
    this.isPrimaryDisabled = false,
    this.isMenuDisabled = false,
    EdsButtonRole role = EdsButtonRole.primary,
    EdsButtonAppearance? appearance,
  }) : appearance = appearance ?? role.appearance;

  final String title;
  final List<EdsMenuItem<T>> items;
  final VoidCallback? action;
  final ValueChanged<T>? onSelected;
  final IconData? icon;
  final String menuAccessibilityLabel;
  final bool isPrimaryDisabled;
  final bool isMenuDisabled;
  final EdsButtonAppearance appearance;

  @override
  State<EdsSplitButton<T>> createState() => _EdsSplitButtonState<T>();
}

class _EdsSplitButtonState<T> extends State<EdsSplitButton<T>> {
  final FocusNode _menuFocus = FocusNode();
  final MenuController _menu = MenuController();

  @override
  void dispose() {
    _menuFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    final hasItems = widget.items.isNotEmpty;
    final hasCallback = widget.onSelected != null;
    final menuEnabled = !widget.isMenuDisabled && hasCallback && hasItems;
    return EdsCommandGroup(
      spacing: 1,
      children: [
        EdsButton.styled(
          widget.title,
          emphasis: widget.appearance.emphasis,
          tone: widget.appearance.tone,
          size: widget.appearance.size,
          icon: widget.icon,
          action: widget.isPrimaryDisabled ? null : widget.action,
        ),
        MenuAnchor(
          controller: _menu,
          childFocusNode: _menuFocus,
          style: MenuStyle(
            backgroundColor: WidgetStatePropertyAll(scheme.surfaceOverlay),
            surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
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
            for (final item in widget.items)
              MenuItemButton(
                leadingIcon: item.icon == null ? null : Icon(item.icon),
                onPressed: menuEnabled && item.enabled
                    ? () => widget.onSelected?.call(item.value)
                    : null,
                child: Text(
                  item.label,
                  style: tokens.typography.edsTextStyle(EdsFontRole.body),
                ),
              ),
          ],
          builder: (context, controller, child) => EdsButton.styled(
            '',
            icon: Icons.keyboard_arrow_down,
            emphasis: widget.appearance.emphasis,
            tone: widget.appearance.tone,
            size: widget.appearance.size,
            tooltip: widget.menuAccessibilityLabel,
            semanticLabel: widget.menuAccessibilityLabel,
            focusNode: _menuFocus,
            action: menuEnabled
                ? () {
                    if (controller.isOpen) {
                      controller.close();
                    } else {
                      _menuFocus.requestFocus();
                      controller.open();
                    }
                  }
                : null,
          ),
        ),
      ],
    );
  }
}
