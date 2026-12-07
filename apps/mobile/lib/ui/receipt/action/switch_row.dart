import 'package:flutter/material.dart';

import 'action_row.dart';

/// Toggle row backed by Flutter's standard focusable [Switch].
class SwitchRow extends StatelessWidget {
  const SwitchRow({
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
      highlightSelected: false,
      onTap: enabled ? () => onChanged!(!value) : null,
      trailing: Switch(
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
