import 'package:flutter/material.dart';

import '../../core/theme/calm_tokens.dart';

String persian(Object value) => value.toString().replaceAllMapped(
  RegExp('[0-9]'),
  (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)],
);

Future<bool?> showSyncSheet(BuildContext context, Widget sheet) =>
    showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: CalmTokens.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => sheet,
    );

class SyncSheet extends StatelessWidget {
  const SyncSheet({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.children,
    required this.confirm,
    required this.cancel,
    this.danger = false,
    this.result = true,
  });
  final IconData icon;
  final String title, description, confirm, cancel;
  final List<Widget> children;
  final bool danger, result;
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: CalmTokens.faint,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: CircleAvatar(
                radius: 34,
                backgroundColor: danger
                    ? CalmTokens.red50
                    : CalmTokens.primary50,
                child: Icon(
                  icon,
                  size: 32,
                  color: danger ? CalmTokens.redDark : CalmTokens.primary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 21,
                color: CalmTokens.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(color: CalmTokens.ink2, height: 1.6),
            ),
            const SizedBox(height: 18),
            ...children,
            const SizedBox(height: 18),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
                backgroundColor: danger
                    ? CalmTokens.redDark
                    : CalmTokens.primary,
              ),
              onPressed: () => Navigator.pop(context, result),
              child: Text(confirm),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                cancel,
                style: const TextStyle(color: CalmTokens.ink2),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
