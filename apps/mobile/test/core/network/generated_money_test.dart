import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

void main() {
  group('Generated smartfinance_api Money wire serialization (INV-7)', () {
    for (final rawAmount in <String>[
      '9223372036854775807',
      '-9223372036854775808',
    ]) {
      test(
        'preserves int64 string precision for amount_minor=$rawAmount',
        () {
          final rawJson = '{"amount_minor":"$rawAmount","currency":"IRR"}';
          final decoded = jsonDecode(rawJson) as Map<String, dynamic>;

          final money = standardSerializers.deserializeWith(
            Money.serializer,
            decoded,
          );
          expect(money, isNotNull);
          expect(money!.amountMinor, isA<String>());
          expect(money.amountMinor, equals(rawAmount));
          expect(money.currency, equals('IRR'));

          final reEncoded = standardSerializers.serializeWith(
            Money.serializer,
            money,
          ) as Map<String, dynamic>;
          expect(reEncoded['amount_minor'], isA<String>());
          expect(reEncoded['amount_minor'], equals(rawAmount));
          expect(reEncoded['currency'], equals('IRR'));
          expect(jsonEncode(reEncoded), equals(rawJson));
        },
      );
    }

    test(
      'rejects numeric amount_minor without coercing via double or num',
      () {
        final invalidPayload = <String, dynamic>{
          'amount_minor': 123,
          'currency': 'IRR',
        };

        expect(
          () => standardSerializers.deserializeWith(
            Money.serializer,
            invalidPayload,
          ),
          throwsA(anyOf(isA<TypeError>(), isA<FormatException>(), isA<Error>())),
        );
      },
    );
  });

  test('readiness preserves additional dependency statuses', () {
    final input = <String, dynamic>{
      'database': 'ok',
      'ai': 'degraded',
      'queue': 'fail',
      'cache': 'ok',
    };
    final checks = standardSerializers.deserializeWith(
      ReadinessChecks.serializer,
      input,
    )!;
    expect(checks.additionalProperties['queue'], CheckStatus.fail);
    expect(checks.additionalProperties['cache'], CheckStatus.ok);
    expect(
      standardSerializers.serializeWith(ReadinessChecks.serializer, checks),
      input,
    );
  });
}
