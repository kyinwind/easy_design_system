import 'package:flutter/material.dart';

import '../../primitives/eds_font.dart';
import '../../theme/eds_theme_scope.dart';
import 'eds_circular_progress.dart';
import 'eds_circular_progress_style.dart';

/// Circular progress with an independently actionable center.
/// The host owns progress and state; a null action disables the button.
class EdsCircularProgressButton extends StatelessWidget {
  const EdsCircularProgressButton({
    super.key,
    required this.progress,
    required this.state,
    this.valueText,
    this.valuePlacement = EdsProgressValuePlacement.center,
    this.style = const EdsCircularProgressStyle(),
    this.title,
    this.content,
    this.semanticLabel,
    this.action,
  });

  final double progress;
  final EdsProgressButtonState state;
  final String? valueText;
  final EdsProgressValuePlacement valuePlacement;
  final EdsCircularProgressStyle style;
  final String? title;
  final Widget? content;
  final String? semanticLabel;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) {
    final scheme = context.edsScheme;
    final tokens = context.edsTokens;
    final chinese = Localizations.maybeLocaleOf(context)?.languageCode == 'zh';
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final fraction = EdsCircularProgress.normalized(progress);
    final displayed = valueText ?? '${(fraction * 100).round()}%';
    final label = title ??
        switch (state) {
          EdsProgressButtonState.idle => chinese ? '开始' : 'Start',
          EdsProgressButtonState.running => chinese ? '暂停' : 'Pause',
          EdsProgressButtonState.paused => chinese ? '继续' : 'Resume',
          EdsProgressButtonState.completed => chinese ? '已完成' : 'Completed',
        };
    final background = switch (state) {
      EdsProgressButtonState.idle =>
        style.idleBackground ?? scheme.surfaceSunken,
      EdsProgressButtonState.running => style.runningBackground ??
          scheme.brandForeground.withValues(alpha: .22),
      EdsProgressButtonState.paused => style.pausedBackground ??
          scheme.warningForeground.withValues(alpha: .18),
      EdsProgressButtonState.completed => style.completedBackground ??
          scheme.successForeground.withValues(alpha: .22),
    };
    final foreground =
        action == null ? scheme.foregroundDisabled : scheme.foregroundPrimary;
    final valueLabel = Text(
      displayed,
      style: tokens.typography.bodyStrong.copyWith(color: foreground),
      textAlign: TextAlign.center,
    );
    final icon = switch (state) {
      EdsProgressButtonState.running => Icons.pause,
      EdsProgressButtonState.completed => Icons.check,
      _ => Icons.play_arrow,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: tokens.spacing.xs,
      children: [
        if (valuePlacement == EdsProgressValuePlacement.top)
          ExcludeSemantics(child: valueLabel),
        SizedBox.square(
          dimension: style.resolvedDiameter,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ExcludeSemantics(
                child: IgnorePointer(
                  child: EdsCircularProgress(progress: progress, style: style),
                ),
              ),
              FractionallySizedBox(
                widthFactor: style.innerDiameter / style.resolvedDiameter,
                heightFactor: style.innerDiameter / style.resolvedDiameter,
                child: Semantics(
                  button: true,
                  enabled: action != null,
                  label: semanticLabel ?? label,
                  value: displayed,
                  onTap: action,
                  excludeSemantics: true,
                  child: ClipOval(
                    child: AnimatedContainer(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: background,
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: action,
                          child: Center(
                            child: Padding(
                              padding: EdgeInsets.all(tokens.spacing.xs),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: tokens.spacing.xxs,
                                  children: [
                                    if (valuePlacement ==
                                        EdsProgressValuePlacement.center)
                                      valueLabel,
                                    content ??
                                        Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              label,
                                              style: tokens.typography.body
                                                  .copyWith(color: foreground),
                                            ),
                                            Icon(icon, color: foreground),
                                          ],
                                        ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (valuePlacement == EdsProgressValuePlacement.bottom)
          ExcludeSemantics(child: valueLabel),
      ],
    );
  }
}
