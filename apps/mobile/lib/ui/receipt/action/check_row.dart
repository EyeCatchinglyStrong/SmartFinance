import 'package:flutter/material.dart';

import 'action_row.dart';

/// Boolean selection row backed by Flutter's standard focusable [Checkbox].
class CheckRow extends StatelessWidget {
  const CheckRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return ActionSelectionRow(
      label: label,
      subtitle: subtitle,
      selected: value,
      enabled: enabled,
      onTap: enabled ? () => onChanged!(!value) : null,
      leading: Checkbox(
        value: value,
        onChanged: enabled ? (next) => onChanged!(next ?? !value) : null,
      ),
    );
  }
}
