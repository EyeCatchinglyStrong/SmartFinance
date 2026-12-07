import 'package:flutter/material.dart';

import 'action_row.dart';

/// Typed single-selection row backed by Flutter's standard focusable [Radio].
class RadioRow<T> extends StatelessWidget {
  const RadioRow({
    super.key,
    required this.label,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.subtitle,
  });

  final String label;
  final T value;
  final T? groupValue;
  final ValueChanged<T?>? onChanged;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    final selected = value == groupValue;
    return ActionSelectionRow(
      label: label,
      subtitle: subtitle,
      selected: selected,
      enabled: enabled,
      onTap: enabled
          ? () {
              if (!selected) {
                onChanged!(value);
              }
            }
          : null,
      leading: Radio<T>(
        value: value,
        groupValue: groupValue,
        onChanged: onChanged,
      ),
    );
  }
}
