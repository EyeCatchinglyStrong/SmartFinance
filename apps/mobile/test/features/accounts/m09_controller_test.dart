import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/balances.dart';
import 'package:smartfinance/data/local/repositories/account_repository.dart';
import 'package:smartfinance/features/accounts/accounts_controller.dart';
import 'package:smartfinance/features/accounts/bin_lookup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ProviderContainer container;
  late BinLookup lookup;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [localVaultOpenerProvider.overrideWithValue(() async => db)],
    );
    final catalog = await loadVerifiedBundledCatalog();
    lookup = BinLookup.fromCatalog(catalog);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  AccountEditController makeController({
    AccountEditMode mode = AccountEditMode.createCard,
    String? existingAccountId,
    String? existingBankId,
    String? existingBin6,
    String? existingLast4,
    String existingAlias = '',
    String existingColorToken = 'primary',
    int existingInitialBalanceMinor = 0,
    bool existingIsPrimary = false,
  }) {
    final controller = AccountEditController(
      binLookup: lookup,
      persistence: container.read(accountPersistenceProvider),
      mode: mode,
      existingAccountId: existingAccountId,
      existingBankId: existingBankId,
      existingBin6: existingBin6,
      existingLast4: existingLast4,
      existingAlias: existingAlias,
      existingColorToken: existingColorToken,
      existingInitialBalanceMinor: existingInitialBalanceMinor,
      existingIsPrimary: existingIsPrimary,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  group('M09 AccountEditController (009/T006)', () {
    test(
      'normalizes Persian and Arabic-Indic digits with separators and validates Luhn',
      () {
        final c = makeController();

        // Valid Luhn 6037991000000004 (bank-melli) in Persian digits with dashes
        c.setCardNumberInput('۶۰۳۷-۹۹۱۰-۰۰۰۰-۰۰۰۴');
        expect(c.digits, '6037991000000004');
        expect(c.isLuhnValid, isTrue);
        expect(c.detectedBankId, 'bank-melli');
        expect(c.effectiveBankNameFa, 'بانک ملی');
        expect(c.isBinUnknown, isFalse);
        expect(c.cardNumberError, isNull);

        // Mutated check digit fails Luhn
        c.setCardNumberInput('٦٠٣٧–٩٩١٠—٠٠٠٠ ٠٠٠٥');
        expect(c.digits, '6037991000000005');
        expect(c.isLuhnValid, isFalse);
        expect(c.cardNumberError, isNotNull);
      },
    );

    test(
      'unknown BIN after 6+ digits requires/allows manual bank pick from catalog',
      () async {
        final c = makeController();
        // Valid Luhn with unknown BIN 411111: 4111 1111 1111 1111
        c.setCardNumberInput('4111 1111 1111 1111');
        expect(c.isLuhnValid, isTrue);
        expect(c.detectedBankId, isNull);
        expect(c.isBinUnknown, isTrue);
        expect(c.bankOptions.map((b) => b.bankId), containsAll([
          'bank-mellat',
          'bank-saderat',
          'bank-melli',
          'bank-tejarat',
          'bank-pasargad',
          'blubank',
          'bank-saman',
        ]));

        // Saving without manual bank pick when BIN is unknown fails validation
        c.setAlias('کارت متفرقه');
        expect(await c.save(), isNull);
        expect(c.bankError, isNotNull);

        // Picking manual bank clears error and saves
        c.selectManualBank('bank-saderat');
        expect(c.effectiveBankId, 'bank-saderat');
        expect(c.effectiveBankNameFa, 'بانک صادرات');

        final savedId = await c.save();
        expect(savedId, isNotNull);

        final row = await (db.select(
          db.accounts,
        )..where((t) => t.id.equals(savedId!))).getSingle();
        expect(row.bankId, 'bank-saderat');
        expect(row.bin6, '411111');
        expect(row.last4, '1111');
        expect(row.maskedNumber, '4111 •••• •••• 1111');
        expect(row.alias, 'کارت متفرقه');
      },
    );

    test(
      'create mode upserts by (bankId, card, last4), enforces single primary, and stores only allowed columns',
      () async {
        final first = makeController();
        first.setCardNumberInput('6104 3370 0000 0008');
        first.setAlias('کارت اول');
        first.setColorToken('teal');
        first.setInitialBalanceMinor(500000);
        first.setIsPrimary(true);
        final firstId = await first.save();
        expect(firstId, isNotNull);

        // Upsert with same (bank-mellat, card, 0008) reuses existing id
        final duplicate = makeController();
        duplicate.setCardNumberInput('6104 3370 0000 0008');
        duplicate.setAlias('کارت حقوق ملت');
        duplicate.setColorToken('green');
        duplicate.setInitialBalanceMinor(900000);
        duplicate.setIsPrimary(true);
        final secondId = await duplicate.save();
        expect(secondId, firstId);

        final allAfterUpsert = await db.select(db.accounts).get();
        expect(allAfterUpsert, hasLength(1));
        final row = allAfterUpsert.single;
        expect(row.bankId, 'bank-mellat');
        expect(row.bin6, '610433');
        expect(row.last4, '0008');
        expect(row.maskedNumber, '6104 •••• •••• 0008');
        expect(row.alias, 'کارت حقوق ملت');
        expect(row.colorToken, 'green');
        expect(row.initialBalanceMinor, 900000);
        expect(row.isPrimary, 1);

        // Second card with isPrimary=true clears previous primary
        final another = makeController();
        another.setCardNumberInput('6037 9910 0000 0004');
        another.setAlias('کارت ملی');
        another.setColorToken('red');
        another.setIsPrimary(true);
        final anotherId = await another.save();
        expect(anotherId, isNotNull);
        expect(anotherId, isNot(firstId));

        final rows = await db.select(db.accounts).get();
        expect(rows, hasLength(2));
        final prev = rows.firstWhere((r) => r.id == firstId);
        final curr = rows.firstWhere((r) => r.id == anotherId);
        expect(prev.isPrimary, 0);
        expect(curr.isPrimary, 1);
      },
    );

    test(
      'edit mode keeps card number read-only masked and updates alias, colorToken, initialBalanceMinor, and isPrimary',
      () async {
        await AccountRepository(db).create(
          id: 'card-edit-1',
          kind: 'card',
          bankId: 'blubank',
          bin6: '621986',
          last4: '4512',
          alias: 'نام قدیم',
          colorToken: 'primary',
          initialBalanceMinor: 100000,
          primary: false,
        );

        final c = makeController(
          mode: AccountEditMode.editCard,
          existingAccountId: 'card-edit-1',
          existingBankId: 'blubank',
          existingBin6: '621986',
          existingLast4: '4512',
          existingAlias: 'نام قدیم',
          existingColorToken: 'primary',
          existingInitialBalanceMinor: 100000,
          existingIsPrimary: false,
        );

        expect(c.maskedCardDisplay, '•••• •••• •••• 4512');
        // Attempting to change card number in edit mode is ignored
        c.setCardNumberInput('6037991000000004');
        expect(c.digits, isEmpty);
        expect(c.maskedCardDisplay, '•••• •••• •••• 4512');

        c.setAlias('بلو روزمره');
        c.setColorToken('orange');
        c.setInitialBalanceMinor(250000);
        c.setIsPrimary(true);

        final savedId = await c.save();
        expect(savedId, 'card-edit-1');

        final updated = await (db.select(
          db.accounts,
        )..where((t) => t.id.equals('card-edit-1'))).getSingle();
        expect(updated.alias, 'بلو روزمره');
        expect(updated.colorToken, 'orange');
        expect(updated.initialBalanceMinor, 250000);
        expect(updated.isPrimary, 1);
        expect(updated.last4, '4512');
      },
    );

    test(
      'negative initialBalanceMinor is allowed for deposit and rejected for cash',
      () async {
        await AccountRepository(db).create(
          id: 'dep-1',
          kind: 'deposit',
          bankId: 'bank-mellat',
          alias: 'حساب جاری',
          initialBalanceMinor: 0,
        );
        final dep = makeController(
          mode: AccountEditMode.editDeposit,
          existingAccountId: 'dep-1',
          existingBankId: 'bank-mellat',
          existingAlias: 'حساب جاری',
        );
        dep.setInitialBalanceMinor(-500000);
        expect(dep.balanceError, isNull);
        expect(await dep.save(), 'dep-1');
        final depRow = await (db.select(
          db.accounts,
        )..where((t) => t.id.equals('dep-1'))).getSingle();
        expect(depRow.initialBalanceMinor, -500000);

        final cash = makeController(mode: AccountEditMode.createCash);
        cash.setAlias('کیف پول');
        cash.setInitialBalanceMinor(-100);
        expect(cash.balanceError, isNotNull);
        expect(await cash.save(), isNull);
      },
    );
  });
}
