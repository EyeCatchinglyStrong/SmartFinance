import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:patrol/patrol.dart';
import 'package:smartfinance/data/local/repositories/settings_repository.dart';
import 'package:smartfinance/data/local/vault.dart';

class _IsolatedVaultKeyStore implements VaultKeyStore {
  _IsolatedVaultKeyStore([Map<String, String>? initial])
    : values = Map<String, String>.from(initial ?? const {});

  final Map<String, String> values;
  int writeCount = 0;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    writeCount++;
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

void main() {
  patrolTest('Android SQLCipher vault rejects an incorrect key', ($) async {
    final rootTemp = await getTemporaryDirectory();
    final tempDir = await rootTemp.createTemp('sf_vault_wrong_key_');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });
    final dbFile = File('${tempDir.path}/vault.sqlite');
    final db = await openLocalVault(
      keyStore: _IsolatedVaultKeyStore(),
      resolveFile: () async => dbFile,
    );
    await db.close();
    await expectLater(
      openLocalVault(
        keyStore: _IsolatedVaultKeyStore({
          'smartfinance.local_database_key': '0123456789abcdef' * 4,
        }),
        resolveFile: () async => dbFile,
      ),
      throwsA(
        isA<LocalVaultException>().having(
          (e) => e.kind,
          'kind',
          LocalVaultErrorKind.keyUnavailable,
        ),
      ),
    );
  }, tags: ['vault_wrong_key']);

  patrolTest(
    'T017 Android SQLCipher vault open, write, close, and reopen preserves app_settings',
    ($) async {
      final rootTemp = await getTemporaryDirectory();
      final tempDir = await rootTemp.createTemp('sf_vault_reopen_t017_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final dbFile = File('${tempDir.path}/vault_reopen_t017.sqlite');
      final keyStore = _IsolatedVaultKeyStore();

      final db1 = await openLocalVault(
        keyStore: keyStore,
        resolveFile: () async => dbFile,
      );
      try {
        final cipherRows = await db1
            .customSelect('PRAGMA cipher_version')
            .get();
        expect(cipherRows, isNotEmpty);
        final cipherVersion = cipherRows.first.readNullable<String>(
          'cipher_version',
        );
        expect(cipherVersion, isNotNull);
        expect(cipherVersion!.trim(), isNotEmpty);

        final userVersion1 = await db1
            .customSelect('PRAGMA user_version')
            .getSingle();
        expect(userVersion1.read<int>('user_version'), 2);

        final tables = await db1
            .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
            .get();
        final tableNames = tables
            .map((row) => row.read<String>('name'))
            .toList();
        expect(tableNames, isNot(contains('smoke')));
        expect(tableNames, contains('app_settings'));

        final taxonomyCount1 = await db1
            .customSelect('SELECT COUNT(*) AS c FROM taxonomy_categories')
            .getSingle();
        expect(taxonomyCount1.read<int>('c'), 62);

        await SettingsRepository(db1)
            .writeSetting('vault_reopen_marker', 't017_persisted');
      } finally {
        await db1.close();
      }

      expect(await dbFile.exists(), isTrue);
      expect(keyStore.writeCount, 1);

      // An encrypted SQLCipher database must not expose the plaintext SQLite header.
      final headerBytes = await dbFile.openRead(0, 16).first;
      expect(
        utf8.decode(headerBytes, allowMalformed: true),
        isNot(startsWith('SQLite format 3')),
      );

      final db2 = await openLocalVault(
        keyStore: keyStore,
        resolveFile: () async => dbFile,
      );
      try {
        expect(keyStore.writeCount, 1);

        final cipherRows2 = await db2
            .customSelect('PRAGMA cipher_version')
            .get();
        expect(cipherRows2, isNotEmpty);
        expect(
          cipherRows2.first.readNullable<String>('cipher_version')?.trim(),
          isNotEmpty,
        );

        final userVersion2 = await db2
            .customSelect('PRAGMA user_version')
            .getSingle();
        expect(userVersion2.read<int>('user_version'), 2);

        final taxonomyCount2 = await db2
            .customSelect('SELECT COUNT(*) AS c FROM taxonomy_categories')
            .getSingle();
        expect(taxonomyCount2.read<int>('c'), 62);

        expect(
          await SettingsRepository(db2).readSetting('vault_reopen_marker'),
          't017_persisted',
        );
      } finally {
        await db2.close();
      }
    },
    tags: ['vault_reopen'],
  );
}
