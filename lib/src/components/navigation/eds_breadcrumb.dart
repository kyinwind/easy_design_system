import 'package:flutter/material.dart';

import '../../primitives/eds_font.dart';
import '../../theme/eds_theme_scope.dart';

/// A caller-owned destination in a navigation path.
@immutable
class EdsBreadcrumbItem {
  const EdsBreadcrumbItem({
    required this.id,
    required this.title,
    this.icon,
    this.isCurrent = false,
    this.isEnabled = true,
    this.action,
  });

  final String id;
  final String title;
  final IconData? icon;
  final bool isCurrent;
  final bool isEnabled;
  final VoidCallback? action;
}

/// Navigation path that wraps at node boundaries.
/// Routing, confirmation and the current destination belong to the host.
class EdsBreadcrumb extends StatelessWidget {
  const EdsBreadcrumb({super.key, required this.items});

  final List<EdsBreadcrumbItem> items;

  @override
  Widget build(BuildContext context) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    return Wrap(
      spacing: tokens.spacing.xs,
      runSpacing: tokens.spacing.xxs,
      children: [
        for (var index = 0; index < items.length; index++)
          Row(
            key: ValueKey(items[index].id),
            mainAxisSize: MainAxisSize.min,
            children: [
              if (index > 0) ...[
                ExcludeSemantics(
                  child: Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left
                        : Icons.chevron_right,
                    size: tokens.typography.captionSize,
                    color: scheme.foregroundTertiary,
                  ),
                ),
                SizedBox(width: tokens.spacing.xs),
              ],
              Flexible(child: _node(context, items[index])),
            ],
          ),
      ],
    );
  }

  Widget _node(BuildContext context, EdsBreadcrumbItem item) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    final actionable = !item.isCurrent && item.action != null;
    final enabled = actionable && item.isEnabled;
    final color = item.isCurrent
        ? scheme.foregroundPrimary
        : actionable && !enabled
            ? scheme.foregroundDisabled
            : scheme.foregroundSecondary;
    final role = item.isCurrent ? EdsFontRole.bodyStrong : EdsFontRole.body;
    final label = Padding(
      padding: EdgeInsets.symmetric(vertical: tokens.spacing.xs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (item.icon != null) ...[
            ExcludeSemantics(
              child: Icon(
                item.icon,
                size: tokens.typography.bodySize,
                color: color,
              ),
            ),
            SizedBox(width: tokens.spacing.xxs),
          ],
          Flexible(
            child: Text(
              item.title,
              style:
                  tokens.typography.edsTextStyle(role).copyWith(color: color),
            ),
          ),
        ],
      ),
    );
    if (!actionable) {
      return Semantics(selected: item.isCurrent, child: label);
    }
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: enabled ? item.action : null,
          borderRadius: BorderRadius.circular(tokens.radius.sm),
          child: label,
        ),
      ),
    );
  }
}
