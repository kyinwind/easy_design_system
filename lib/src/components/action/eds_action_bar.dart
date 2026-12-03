import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../primitives/eds_font.dart';
import '../../theme/eds_theme_scope.dart';
import '../../widgets/eds_button.dart';
import 'eds_action_item.dart';
import 'eds_command_group.dart';

enum EdsActionBarAlignment { leading, center, trailing }

enum EdsActionBarLayoutStyle { automatic, horizontal, wrapping, compact }

/// Focus-scoped shortcuts and adaptive command layout.
///
/// Supply stable item IDs when commands can be reordered. Without IDs the
/// list position is used. Duplicate shortcuts use the first enabled item.
class EdsActionBar extends StatelessWidget {
  const EdsActionBar(
    this.items, {
    super.key,
    this.alignment = EdsActionBarAlignment.trailing,
    this.size = EdsButtonSize.regular,
    this.layoutStyle = EdsActionBarLayoutStyle.automatic,
  });

  final List<EdsActionItem> items;
  final EdsActionBarAlignment alignment;
  final EdsButtonSize size;
  final EdsActionBarLayoutStyle layoutStyle;

  AlignmentDirectional get _alignment => switch (alignment) {
        EdsActionBarAlignment.leading => AlignmentDirectional.centerStart,
        EdsActionBarAlignment.center => AlignmentDirectional.center,
        EdsActionBarAlignment.trailing => AlignmentDirectional.centerEnd,
      };

  WrapAlignment get _wrapAlignment => switch (alignment) {
        EdsActionBarAlignment.leading => WrapAlignment.start,
        EdsActionBarAlignment.center => WrapAlignment.center,
        EdsActionBarAlignment.trailing => WrapAlignment.end,
      };

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final locale = Localizations.maybeLocaleOf(context) ?? const Locale('en');
    final platform = Theme.of(context).platform;
    final shortcuts = <ShortcutActivator, VoidCallback>{};
    for (final item in items) {
      final shortcut = item.shortcut;
      if (item.enabled && shortcut != null && shortcut.isValid) {
        shortcuts.putIfAbsent(shortcut.activator(platform), () => item.action);
      }
    }
    return CallbackShortcuts(
      bindings: shortcuts,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final gap = context.edsTokens.spacing.xs;
          final compact = layoutStyle == EdsActionBarLayoutStyle.compact ||
              (layoutStyle == EdsActionBarLayoutStyle.automatic &&
                  _regularWidth(context, locale, gap) > constraints.maxWidth);
          final buttons = [
            for (var index = 0; index < items.length; index++)
              _button(items[index], index, locale, platform, compact),
          ];
          if (compact) {
            return Align(
              alignment: _alignment,
              heightFactor: 1,
              child: EdsCommandGroup(
                spacing: context.edsTokens.spacing.xxs,
                children: buttons,
              ),
            );
          }
          if (layoutStyle == EdsActionBarLayoutStyle.wrapping) {
            return Align(
              alignment: _alignment,
              heightFactor: 1,
              child: Wrap(
                spacing: gap,
                runSpacing: gap,
                alignment: _wrapAlignment,
                children: buttons,
              ),
            );
          }
          return Align(
            alignment: _alignment,
            heightFactor: 1,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: gap,
                children: buttons,
              ),
            ),
          );
        },
      ),
    );
  }

  // Match the existing EDS button label, icon, padding and outline metrics.
  // Measuring synchronously avoids an initial expanded-frame flash.
  double _regularWidth(BuildContext context, Locale locale, double gap) {
    final tokens = context.edsTokens;
    final style = tokens.typography.edsTextStyle(EdsFontRole.bodyStrong);
    final scaler = MediaQuery.textScalerOf(context);
    var total = gap * (items.length - 1);
    for (final item in items) {
      final appearance = item.resolvedAppearance(size);
      final visual = appearance.resolve(
        tokens: tokens,
        scheme: context.edsScheme,
        seeds: context.edsSeeds,
        brightness: context.edsBrightness,
        style: context.edsThemeData.colorStyle,
      );
      final painter = TextPainter(
        text: TextSpan(text: item.resolvedTitle(locale), style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        locale: locale,
        maxLines: 1,
      )..layout();
      total += painter.width + visual.horizontalPadding * 2;
      painter.dispose();
      if (item.resolvedIcon != null) {
        total += tokens.typography.bodyStrongSize + tokens.spacing.xxs;
      }
      if (visual.borderColor != null) total += visual.borderWidth * 2;
    }
    return total;
  }

  Widget _button(
    EdsActionItem item,
    int index,
    Locale locale,
    TargetPlatform platform,
    bool compact,
  ) {
    final title = item.resolvedTitle(locale);
    final appearance = item.resolvedAppearance(size);
    final shortcut = item.shortcut;
    final hint = shortcut != null && shortcut.isValid
        ? shortcut.displayString(platform)
        : null;
    return Semantics(
      key: item.id == null ? ValueKey(index) : ValueKey(item.id),
      hint: hint,
      child: EdsButton.styled(
        title,
        emphasis: compact ? EdsButtonEmphasis.plain : appearance.emphasis,
        tone: appearance.tone,
        size: appearance.size,
        icon: item.resolvedIcon,
        tooltip: hint == null ? title : '$title ($hint)',
        action: item.enabled ? item.action : null,
      ),
    );
  }
}
