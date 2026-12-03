import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A logical key chord. Primary means Command on Apple, Control elsewhere.
@immutable
class EdsActionShortcut {
  const EdsActionShortcut(
    this.key, {
    this.primary = false,
    this.control = false,
    this.alt = false,
    this.shift = false,
    this.meta = false,
  });

  const EdsActionShortcut.command(this.key)
      : primary = true,
        control = false,
        alt = false,
        shift = false,
        meta = false;

  static const commandN = EdsActionShortcut.command(LogicalKeyboardKey.keyN);
  static const commandS = EdsActionShortcut.command(LogicalKeyboardKey.keyS);
  static const commandD = EdsActionShortcut.command(LogicalKeyboardKey.keyD);
  static const commandO = EdsActionShortcut.command(LogicalKeyboardKey.keyO);
  static const commandE = EdsActionShortcut.command(LogicalKeyboardKey.keyE);
  static const delete = EdsActionShortcut(LogicalKeyboardKey.delete);
  static const escape = EdsActionShortcut(LogicalKeyboardKey.escape);

  final LogicalKeyboardKey key;
  final bool primary;
  final bool control;
  final bool alt;
  final bool shift;
  final bool meta;

  bool get isValid => !{
        LogicalKeyboardKey.control,
        LogicalKeyboardKey.controlLeft,
        LogicalKeyboardKey.controlRight,
        LogicalKeyboardKey.shift,
        LogicalKeyboardKey.shiftLeft,
        LogicalKeyboardKey.shiftRight,
        LogicalKeyboardKey.alt,
        LogicalKeyboardKey.altLeft,
        LogicalKeyboardKey.altRight,
        LogicalKeyboardKey.meta,
        LogicalKeyboardKey.metaLeft,
        LogicalKeyboardKey.metaRight,
      }.contains(key);

  bool _apple(TargetPlatform platform) =>
      platform == TargetPlatform.macOS || platform == TargetPlatform.iOS;

  SingleActivator activator(TargetPlatform platform) => SingleActivator(
        key,
        control: control || (primary && !_apple(platform)),
        alt: alt,
        shift: shift,
        meta: meta || (primary && _apple(platform)),
        includeRepeats: false,
      );

  String displayString(TargetPlatform platform) {
    final chord = activator(platform);
    final label = key == LogicalKeyboardKey.escape ? 'Esc' : key.keyLabel;
    if (_apple(platform)) {
      return [
        if (chord.control) '⌃',
        if (chord.alt) '⌥',
        if (chord.shift) '⇧',
        if (chord.meta) '⌘',
        label.toUpperCase(),
      ].join();
    }
    return [
      if (chord.control) 'Ctrl',
      if (chord.alt) 'Alt',
      if (chord.shift) 'Shift',
      if (chord.meta) 'Meta',
      label.toUpperCase(),
    ].join('+');
  }
}
