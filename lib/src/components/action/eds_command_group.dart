import 'package:flutter/material.dart';

import '../../theme/eds_theme_scope.dart';

/// A themed container for related commands. Child actions remain independent.
/// Wrap keeps the commands usable when a toolbar becomes narrow.
class EdsCommandGroup extends StatelessWidget {
  const EdsCommandGroup({
    super.key,
    required this.children,
    this.spacing = 2,
  }) : assert(spacing >= 0);

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final tokens = context.edsTokens;
    final scheme = context.edsScheme;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: scheme.surfaceSunken,
        borderRadius: BorderRadius.circular(tokens.radius.md),
        border: Border.all(
          color: scheme.borderDefault,
          width: tokens.stroke.hairline,
        ),
      ),
      child: Wrap(
        spacing: spacing,
        runSpacing: spacing,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      ),
    );
  }
}
