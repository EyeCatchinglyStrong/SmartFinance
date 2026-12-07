import 'package:flutter/widgets.dart';

final RegExp _latinCharPattern = RegExp('[A-Za-z]');
final RegExp _persianArabicCharPattern = RegExp(r'[\u0600-\u06FF]');

/// Returns `true` when [value] contains Latin letters and no Arabic/Persian script.
bool isLatinOnlyText(String value) =>
    _latinCharPattern.hasMatch(value) &&
    !_persianArabicCharPattern.hasMatch(value);

class LtrIsland extends StatelessWidget {
  const LtrIsland({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: TextDirection.ltr, child: child);
}
