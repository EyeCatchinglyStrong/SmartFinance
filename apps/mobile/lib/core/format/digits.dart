String toPersianDigits(String value) => value.replaceAllMapped(
  RegExp(r'[0-9]'),
  (m) => String.fromCharCode(0x06F0 + int.parse(m[0]!)),
);
