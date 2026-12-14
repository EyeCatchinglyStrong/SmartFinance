import 'package:drift/drift.dart';

import '../app_database.dart';

class AccountRepository {
  AccountRepository(this._db, {int Function()? now})
    : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final AppDatabase _db;
  final int Function() _now;

  Future<String> upsertDiscovered({
    required String id,
    String? bankId,
    required String senderId,
    required String last4,
    String? bin6,
    String kind = 'card',
  }) {
    _validateDigits(bin6, last4);
    return _db.transaction(() async {
      final matches =
          await (_db.select(_db.accounts)
                ..where(
                  (row) =>
                      row.deletedAt.isNull() &
                      row.kind.equals(kind) &
                      row.last4.equals(last4) &
                      (bankId == null
                          ? row.bankId.isNull() & row.senderId.equals(senderId)
                          : row.bankId.equals(bankId)),
                )
                ..limit(1))
              .getSingleOrNull();
      if (matches != null) return matches.id;
      if (bankId != null) {
        final unassigned =
            await (_db.select(_db.accounts)
                  ..where(
                    (row) =>
                        row.deletedAt.isNull() &
                        row.kind.equals(kind) &
                        row.last4.equals(last4) &
                        row.bankId.isNull() &
                        row.senderId.equals(senderId),
                  )
                  ..limit(1))
                .getSingleOrNull();
        if (unassigned != null) {
          await (_db.update(
            _db.accounts,
          )..where((row) => row.id.equals(unassigned.id))).write(
            AccountsCompanion(
              bankId: Value(bankId),
              updatedAt: Value(_now()),
              version: Value(unassigned.version + 1),
            ),
          );
          return unassigned.id;
        }
      }
      await create(
        id: id,
        kind: kind,
        bankId: bankId,
        senderId: senderId,
        bin6: bin6,
        last4: last4,
        autoDiscovered: true,
      );
      return id;
    });
  }

  Future<void> create({
    required String id,
    required String kind,
    String? bankId,
    String? senderId,
    String? bin6,
    String? last4,
    String alias = '',
    String colorToken = 'ink',
    bool primary = false,
    bool autoDiscovered = false,
    int initialBalanceMinor = 0,
  }) {
    _validateDigits(bin6, last4);
    return _db.transaction(() async {
      final now = _now();
      if (primary) await _clearPrimary(now, except: id);
      await _db
          .into(_db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: id,
              kind: kind,
              createdAt: now,
              updatedAt: now,
              bankId: Value(bankId),
              senderId: Value(senderId),
              bin6: Value(bin6),
              last4: Value(last4),
              maskedNumber: Value(_mask(bin6, last4)),
              alias: Value(alias),
              colorToken: Value(colorToken),
              isPrimary: Value(primary ? 1 : 0),
              isAutoDiscovered: Value(autoDiscovered ? 1 : 0),
              initialBalanceMinor: Value(initialBalanceMinor),
            ),
          );
    });
  }

  Future<void> update(
    String id, {
    String? alias,
    String? colorToken,
    bool? primary,
    int? initialBalanceMinor,
    bool? archived,
  }) {
    return _db.transaction(() async {
      final account = await _active(id);
      if (account == null) return;
      final now = _now();
      if (primary == true) await _clearPrimary(now, except: id);
      await (_db.update(_db.accounts)..where((row) => row.id.equals(id))).write(
        AccountsCompanion(
          alias: alias == null ? const Value.absent() : Value(alias),
          colorToken: colorToken == null
              ? const Value.absent()
              : Value(colorToken),
          isPrimary: primary == null
              ? const Value.absent()
              : Value(primary ? 1 : 0),
          initialBalanceMinor: initialBalanceMinor == null
              ? const Value.absent()
              : Value(initialBalanceMinor),
          archivedAt: archived == null
              ? const Value.absent()
              : Value(archived ? now : null),
          updatedAt: Value(now),
          version: Value(account.version + 1),
        ),
      );
    });
  }

  Future<void> archive(String id) => _setArchived(id, archived: true);

  Future<void> unarchive(String id) => _setArchived(id, archived: false);

  Future<void> softDelete(String id) {
    return _db.transaction(() async {
      final account = await _active(id);
      if (account == null) return;
      final now = _now();
      await (_db.update(_db.accounts)..where((row) => row.id.equals(id))).write(
        AccountsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          version: Value(account.version + 1),
        ),
      );
    });
  }

  Stream<List<Account>> watchAll({bool includeArchived = false}) =>
      (_db.select(_db.accounts)
            ..where(
              (row) => includeArchived
                  ? row.deletedAt.isNull()
                  : row.deletedAt.isNull() & row.archivedAt.isNull(),
            )
            ..orderBy([
              (row) => OrderingTerm.desc(row.isPrimary),
              (row) => OrderingTerm.asc(row.createdAt),
            ]))
          .watch();

  Future<void> _setArchived(String id, {required bool archived}) {
    return _db.transaction(() async {
      final account = await _active(id);
      if (account == null) return;
      final isArchived = account.archivedAt != null;
      if (isArchived == archived) return;
      final now = _now();
      await (_db.update(_db.accounts)..where(
            (row) =>
                row.id.equals(id) &
                row.deletedAt.isNull() &
                (archived
                    ? row.archivedAt.isNull()
                    : row.archivedAt.isNotNull()),
          ))
          .write(
            AccountsCompanion(
              archivedAt: Value(archived ? now : null),
              updatedAt: Value(now),
              version: Value(account.version + 1),
            ),
          );
    });
  }

  Future<Account?> _active(String id) =>
      (_db.select(_db.accounts)
            ..where((row) => row.id.equals(id) & row.deletedAt.isNull()))
          .getSingleOrNull();

  Future<void> _clearPrimary(int now, {required String except}) async {
    final existing =
        await (_db.select(_db.accounts)..where(
              (row) =>
                  row.isPrimary.equals(1) &
                  row.deletedAt.isNull() &
                  row.id.equals(except).not(),
            ))
            .getSingleOrNull();
    if (existing == null) return;
    await (_db.update(
      _db.accounts,
    )..where((row) => row.id.equals(existing.id))).write(
      AccountsCompanion(
        isPrimary: const Value(0),
        updatedAt: Value(now),
        version: Value(existing.version + 1),
      ),
    );
  }

  static void _validateDigits(String? bin6, String? last4) {
    if ((bin6 != null && !RegExp(r'^[0-9]{6}$').hasMatch(bin6)) ||
        (last4 != null && !RegExp(r'^[0-9]{4}$').hasMatch(last4))) {
      throw ArgumentError('Expected a six-digit BIN and/or four-digit suffix.');
    }
  }

  static String? _mask(String? bin6, String? last4) => last4 == null
      ? null
      : '${bin6?.substring(0, 4) ?? '••••'} •••• •••• $last4';
}
