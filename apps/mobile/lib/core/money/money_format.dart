/// 001 foundation formatter: grouped Persian integer, U+066C separators, prefix minus.
String formatFoundationMoney(int minor, {required bool toman}) {
  final negative = minor < 0;
  final magnitude = negative ? BigInt.from(minor).abs() : BigInt.from(minor);
  final shown = toman ? magnitude ~/ BigInt.from(10) : magnitude;
  final raw = shown.toString();
  final grouped = raw.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '٬',
  );
  final persian = grouped.replaceAllMapped(
    RegExp(r'[0-9]'),
    (m) => String.fromCharCode(0x06F0 + int.parse(m[0]!)),
  );
  return '${negative ? '-' : ''}$persian';
}
