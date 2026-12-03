import 'package:flutter/widgets.dart';

/// Only session-approved writes are exposed to custom control builders.
class EdsSettingRowContext<T extends Object> {
  const EdsSettingRowContext({
    required this.itemId,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String itemId;
  final T value;
  final bool enabled;
  final ValueChanged<T>? onChanged;
}

typedef EdsSettingCustomBuilder<T extends Object> = Widget Function(
  BuildContext context,
  EdsSettingRowContext<T> row,
);

typedef _ErasedBuilder = Widget Function(
  BuildContext context,
  EdsSettingRowContext<Object> row,
);

/// Host-owned registry; register before mounting the renderer.
class EdsSettingRowRegistry {
  final _builders = <String, _ErasedBuilder>{};

  void register<T extends Object>(
    String id,
    EdsSettingCustomBuilder<T> builder,
  ) {
    if (id.trim().isEmpty || _builders.containsKey(id)) {
      throw ArgumentError('Invalid or duplicate custom control ID');
    }
    _builders[id] = (context, row) {
      if (row.value is! T) {
        throw StateError('Custom control type mismatch');
      }
      return builder(
        context,
        EdsSettingRowContext<T>(
          itemId: row.itemId,
          value: row.value as T,
          enabled: row.enabled,
          onChanged: row.onChanged == null
              ? null
              : (value) {
                  row.onChanged!(value);
                },
        ),
      );
    };
  }

  Widget? build(
    String id,
    BuildContext context,
    EdsSettingRowContext<Object> row,
  ) =>
      _builders[id]?.call(context, row);
}
