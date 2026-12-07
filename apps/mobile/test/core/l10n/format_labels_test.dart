import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/l10n/format_labels.dart';

void main() {
  test('pure formatter labels match Persian ARB catalog', () {
    final catalog = jsonDecode(
      File('lib/core/l10n/app_fa.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(FormatLabels.today, catalog['today']);
    expect(FormatLabels.yesterday, catalog['yesterday']);
    expect(FormatLabels.rial, catalog['rial']);
    expect(FormatLabels.toman, catalog['toman']);
    expect(FormatLabels.weekdays, [
      catalog['weekdayMonday'],
      catalog['weekdayTuesday'],
      catalog['weekdayWednesday'],
      catalog['weekdayThursday'],
      catalog['weekdayFriday'],
      catalog['weekdaySaturday'],
      catalog['weekdaySunday'],
    ]);
    expect(FormatLabels.months, [
      catalog['monthFarvardin'],
      catalog['monthOrdibehesht'],
      catalog['monthKhordad'],
      catalog['monthTir'],
      catalog['monthMordad'],
      catalog['monthShahrivar'],
      catalog['monthMehr'],
      catalog['monthAban'],
      catalog['monthAzar'],
      catalog['monthDey'],
      catalog['monthBahman'],
      catalog['monthEsfand'],
    ]);
  });
}
