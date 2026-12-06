import 'package:flutter/widgets.dart';

class LtrIsland extends StatelessWidget {
  const LtrIsland({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: TextDirection.ltr, child: child);
}
