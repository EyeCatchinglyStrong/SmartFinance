import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/rule_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AppDatabase openInMemoryDb() {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  group('RuleRepository upsertFromCorrection & findActive', () {
    test(
      'creates a learned rule and updates the active rule in place on repeated correction',
      () async {
        final db = openInMemoryDb();
        final repo = RuleRepository(db);

        final firstId = await repo.upsertFromCorrection(
          'snappfood',
          'food.delivery',
          id: 'rule-1',
        );
        expect(firstId, 'rule-1');

        final created = await repo.findActive('snappfood');
        expect(created, isNotNull);
        expect(created!.id, 'rule-1');
        expect(created.merchantKey, 'snappfood');
        expect(created.categoryId, 'food.delivery');
        expect(created.userCategoryId, isNull);
        expect(created.origin, 'learned');
        expect(created.isActive, 1);
        expect(created.version, 1);

        // Seed a user category so we can verify setting and then clearing
        // userCategoryId in place.
        await db.into(db.userCategories).insert(
              UserCategoriesCompanion.insert(
                id: 'ucat-1',
                parentCategoryId: 'food',
                name: 'Lunch',
                createdAt: 1000,
                updatedAt: 1000,
              ),
            );

        final secondId = await repo.upsertFromCorrection(
          'snappfood',
          'food.restaurant',
          id: 'rule-2',
          userCategoryId: 'ucat-1',
        );
        expect(secondId, 'rule-1');

        final updatedWithUserCat = await repo.findActive('snappfood');
        expect(updatedWithUserCat, isNotNull);
        expect(updatedWithUserCat!.id, 'rule-1');
        expect(updatedWithUserCat.categoryId, 'food.restaurant');
        expect(updatedWithUserCat.userCategoryId, 'ucat-1');
        expect(updatedWithUserCat.version, 2);

        final thirdId = await repo.upsertFromCorrection(
          'snappfood',
          'food.restaurant',
          id: 'rule-3',
          userCategoryId: null,
        );
        expect(thirdId, 'rule-1');

        final updatedCleared = await repo.findActive('snappfood');
        expect(updatedCleared, isNotNull);
        expect(updatedCleared!.id, 'rule-1');
        expect(updatedCleared.categoryId, 'food.restaurant');
        expect(updatedCleared.userCategoryId, isNull);
        expect(updatedCleared.origin, 'learned');
        expect(updatedCleared.isActive, 1);
        expect(updatedCleared.version, 3);

        final allForMerchant = await (db.select(
          db.rules,
        )..where((row) => row.merchantKey.equals('snappfood'))).get();
        expect(allForMerchant, hasLength(1));
      },
    );

    test('throws ArgumentError when merchantKey is blank', () async {
      final db = openInMemoryDb();
      final repo = RuleRepository(db);

      for (final blank in ['', ' ', '   ', '\t\n']) {
        await expectLater(
          () => repo.upsertFromCorrection(
            blank,
            'food.delivery',
            id: 'rule-blank',
          ),
          throwsArgumentError,
        );
      }

      expect(await db.select(db.rules).get(), isEmpty);
    });

    test(
      'inserts a new active rule when prior rule is soft-deleted or inactive, enforcing one active rule per merchantKey',
      () async {
        final db = openInMemoryDb();
        final repo = RuleRepository(db);

        // 1. Soft-deleted prior rule.
        final deletedId = await repo.upsertFromCorrection(
          'snappfood',
          'food.delivery',
          id: 'rule-deleted',
        );
        expect(deletedId, 'rule-deleted');

        await (db.update(
          db.rules,
        )..where((row) => row.id.equals('rule-deleted'))).write(
          const RulesCompanion(deletedAt: Value(1000)),
        );
        expect(await repo.findActive('snappfood'), isNull);

        final replacementAfterDelete = await repo.upsertFromCorrection(
          'snappfood',
          'food.restaurant',
          id: 'rule-after-delete',
        );
        expect(replacementAfterDelete, 'rule-after-delete');

        // 2. Inactive prior rule (isActive == 0).
        await (db.update(
          db.rules,
        )..where((row) => row.id.equals('rule-after-delete'))).write(
          const RulesCompanion(isActive: Value(0)),
        );
        expect(await repo.findActive('snappfood'), isNull);

        final replacementAfterInactive = await repo.upsertFromCorrection(
          'snappfood',
          'food.cafe',
          id: 'rule-active',
        );
        expect(replacementAfterInactive, 'rule-active');

        final active = await repo.findActive('snappfood');
        expect(active, isNotNull);
        expect(active!.id, 'rule-active');
        expect(active.categoryId, 'food.cafe');
        expect(active.isActive, 1);
        expect(active.deletedAt, isNull);

        final allRows = await (db.select(
          db.rules,
        )..where((row) => row.merchantKey.equals('snappfood'))).get();
        expect(allRows, hasLength(3));

        // Partial unique index rules_active_merchant rejects a second active
        // non-deleted rule for the same merchantKey.
        await expectLater(
          () => db.into(db.rules).insert(
                RulesCompanion.insert(
                  id: 'rule-conflicting',
                  merchantKey: 'snappfood',
                  categoryId: 'food.delivery',
                  origin: 'user',
                  createdAt: 2000,
                  updatedAt: 2000,
                ),
              ),
          throwsA(isA<SqliteException>()),
        );
      },
    );
  });
}
