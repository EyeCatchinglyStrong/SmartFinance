import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:drift/backends.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/balances.dart';
import 'package:smartfinance/data/local/repositories/settings_repository.dart';
import 'package:smartfinance/data/local/vault.dart';
import 'package:sqlite3/sqlite3.dart' show Database;

class _MemoryVaultKeyStore implements VaultKeyStore {
  _MemoryVaultKeyStore([Map<String, String>? initial])
    : values = Map<String, String>.from(initial ?? const {});

  final Map<String, String> values;
  final List<String> events = <String>[];
  int writeCount = 0;

  @override
  Future<String?> read(String key) async {
    events.add('read:$key');
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    events.add('write:$key');
    writeCount++;
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    events.add('delete:$key');
    values.remove(key);
  }
}

class _FixedByteRandom implements Random {
  _FixedByteRandom(this._bytes);

  final List<int> _bytes;
  int _index = 0;

  @override
  int nextInt(int max) {
    final value = _bytes[_index % _bytes.length];
    _index++;
    return value % max;
  }

  @override
  bool nextBool() => nextInt(2) == 1;

  @override
  double nextDouble() => nextInt(1000) / 1000;
}

class _FakeVaultRawDatabase implements VaultRawDatabase {
  _FakeVaultRawDatabase({
    this.cipherVersionRows = const [
      {'cipher_version': '4.6.1 community'},
    ],
    this.onExecute,
    this.onKeyedRead,
    this.events,
  });

  final List<Map<String, Object?>> cipherVersionRows;
  final void Function(String sql)? onExecute;
  final void Function(String sql)? onKeyedRead;
  final List<String>? events;
  final List<String> executedSql = <String>[];

  @override
  void execute(String sql) {
    executedSql.add(sql);
    events?.add('execute:$sql');
    onExecute?.call(sql);
  }

  @override
  List<Map<String, Object?>> select(String sql) {
    executedSql.add(sql);
    events?.add('select:$sql');
    if (sql == 'PRAGMA cipher_version') {
      return cipherVersionRows;
    }
    onKeyedRead?.call(sql);
    return const [
      {'count(*)': 0},
    ];
  }
}

class _RealSqliteVaultRawDb implements VaultRawDatabase {
  const _RealSqliteVaultRawDb(this._database);

  final Database _database;

  @override
  void execute(String sql) => _database.execute(sql);

  @override
  List<Map<String, Object?>> select(String sql) => _database.select(sql);
}

class _FileBackedCipherStubRawDb implements VaultRawDatabase {
  const _FileBackedCipherStubRawDb(this._database, this._executedSql);

  final Database _database;
  final List<String> _executedSql;

  @override
  void execute(String sql) {
    _executedSql.add(sql);
    _database.execute(sql);
  }

  @override
  List<Map<String, Object?>> select(String sql) {
    _executedSql.add(sql);
    if (sql == 'PRAGMA cipher_version') {
      return const [
        {'cipher_version': '4.6.1 community'},
      ];
    }
    return _database.select(sql);
  }
}

class _CloseTrackingExecutor implements QueryExecutor {
  _CloseTrackingExecutor(this._inner);

  final QueryExecutor _inner;
  bool closed = false;

  @override
  SqlDialect get dialect => _inner.dialect;

  @override
  Future<bool> ensureOpen(QueryExecutorUser user) => _inner.ensureOpen(user);

  @override
  Future<List<Map<String, Object?>>> runSelect(
    String statement,
    List<Object?> args,
  ) => _inner.runSelect(statement, args);

  @override
  Future<int> runInsert(String statement, List<Object?> args) =>
      _inner.runInsert(statement, args);

  @override
  Future<int> runUpdate(String statement, List<Object?> args) =>
      _inner.runUpdate(statement, args);

  @override
  Future<int> runDelete(String statement, List<Object?> args) =>
      _inner.runDelete(statement, args);

  @override
  Future<void> runCustom(String statement, [List<Object?>? args]) =>
      _inner.runCustom(statement, args);

  @override
  Future<void> runBatched(BatchedStatements statements) =>
      _inner.runBatched(statements);

  @override
  TransactionExecutor beginTransaction() => _inner.beginTransaction();

  @override
  QueryExecutor beginExclusive() => _inner.beginExclusive();

  @override
  Future<void> close() async {
    closed = true;
    await _inner.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const keyName = 'smartfinance.local_database_key';

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('sf_vault_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('absent file and absent key generates 32-byte hex key, stores it before open, and yields open AppDatabase', () async {
    final file = File('${tempDir.path}/smartfinance.sqlite');
    final store = _MemoryVaultKeyStore();
    final bytes = List<int>.generate(32, (i) => i);
    final expectedHex = bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    final events = store.events;
    late _FakeVaultRawDatabase fakeRawDb;

    final db = await openLocalVault(
      keyStore: store,
      resolveFile: () async => file,
      isAndroid: () => true,
      prepareCipher: () async {},
      random: _FixedByteRandom(bytes),
      openExecutor: (target, setup) {
        events.add('openExecutor:${target.path}');
        return NativeDatabase.memory(
          setup: (_) {
            fakeRawDb = _FakeVaultRawDatabase(events: events);
            setup(fakeRawDb);
          },
        );
      },
    );
    addTearDown(db.close);

    expect(store.values[keyName], expectedHex);
    expect(store.values[keyName], matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(store.writeCount, 1);
    final writeIndex = events.indexOf('write:$keyName');
    final pragmaKeyIndex = events.indexOf(
      'execute:PRAGMA key = "x\'$expectedHex\'"',
    );
    expect(writeIndex, greaterThanOrEqualTo(0));
    expect(pragmaKeyIndex, greaterThan(writeIndex));
    expect(fakeRawDb.executedSql, [
      'PRAGMA key = "x\'$expectedHex\'"',
      'PRAGMA cipher_version',
      'SELECT count(*) FROM sqlite_master',
    ]);

    final rows = await db
        .customSelect('SELECT count(*) AS c FROM taxonomy_categories')
        .getSingle();
    expect(rows.read<int>('c'), 62);
  });

  test(
    'existing file and existing key reuses stored key without overwriting it',
    () async {
      final file = File('${tempDir.path}/smartfinance.sqlite');
      final sentinel = <int>[1, 2, 3, 4, 5, 6, 7, 8];
      await file.writeAsBytes(sentinel, flush: true);

      final existingKey = List.filled(64, 'a').join();
      final store = _MemoryVaultKeyStore({keyName: existingKey});
      late _FakeVaultRawDatabase fakeRawDb;

      final db = await openLocalVault(
        keyStore: store,
        resolveFile: () async => file,
        isAndroid: () => true,
        prepareCipher: () async {},
        openExecutor: (_, setup) => NativeDatabase.memory(
          setup: (_) {
            fakeRawDb = _FakeVaultRawDatabase();
            setup(fakeRawDb);
          },
        ),
      );
      addTearDown(db.close);

      expect(store.writeCount, 0);
      expect(store.values[keyName], existingKey);
      expect(fakeRawDb.executedSql, [
        'PRAGMA key = "x\'$existingKey\'"',
        'PRAGMA cipher_version',
        'SELECT count(*) FROM sqlite_master',
      ]);
      expect(await file.readAsBytes(), sentinel);
    },
  );

  test('existing file and missing key fails with keyUnavailable and leaves sentinel file untouched', () async {
    final file = File('${tempDir.path}/smartfinance.sqlite');
    final sentinel = <int>[9, 8, 7, 6, 5, 4, 3, 2, 1];
    await file.writeAsBytes(sentinel, flush: true);

    final store = _MemoryVaultKeyStore();
    var executorCalled = false;

    await expectLater(
      openLocalVault(
        keyStore: store,
        resolveFile: () async => file,
        isAndroid: () => true,
        prepareCipher: () async {},
        openExecutor: (_, _) {
          executorCalled = true;
          return NativeDatabase.memory();
        },
      ),
      throwsA(
        isA<LocalVaultException>().having(
          (e) => e.kind,
          'kind',
          LocalVaultErrorKind.keyUnavailable,
        ),
      ),
    );

    expect(executorCalled, isFalse);
    expect(store.writeCount, 0);
    expect(await file.exists(), isTrue);
    expect(await file.readAsBytes(), sentinel);
  });

  test(
    'wrong key fails with keyUnavailable and preserves sentinel file contents',
    () async {
      final file = File('${tempDir.path}/smartfinance.sqlite');
      final sentinel = <int>[10, 20, 30, 40, 50];
      await file.writeAsBytes(sentinel, flush: true);

      final syntheticKey = '0123456789abcdef' * 4;
      final store = _MemoryVaultKeyStore({keyName: syntheticKey});
      late _CloseTrackingExecutor tracked;

      await expectLater(
        openLocalVault(
          keyStore: store,
          resolveFile: () async => file,
          isAndroid: () => true,
          prepareCipher: () async {},
          openExecutor: (_, setup) {
            tracked = _CloseTrackingExecutor(
              NativeDatabase.memory(
                setup: (_) => setup(
                  _FakeVaultRawDatabase(
                    onKeyedRead: (_) {
                      throw SqliteException(26, 'file is not a database');
                    },
                  ),
                ),
              ),
            );
            return tracked;
          },
        ),
        throwsA(
          isA<LocalVaultException>().having(
            (e) => e.kind,
            'kind',
            LocalVaultErrorKind.keyUnavailable,
          ),
        ),
      );

      expect(tracked.closed, isTrue);
      expect(await file.readAsBytes(), sentinel);
    },
  );

  test('invalid stored key format fails with keyUnavailable and preserves sentinel file', () async {
    final file = File('${tempDir.path}/smartfinance.sqlite');
    final sentinel = <int>[11, 22, 33, 44];
    await file.writeAsBytes(sentinel, flush: true);

    final store = _MemoryVaultKeyStore({keyName: 'invalid-key-format'});
    var executorCalled = false;

    await expectLater(
      openLocalVault(
        keyStore: store,
        resolveFile: () async => file,
        isAndroid: () => true,
        prepareCipher: () async {},
        openExecutor: (_, _) {
          executorCalled = true;
          return NativeDatabase.memory();
        },
      ),
      throwsA(
        isA<LocalVaultException>().having(
          (e) => e.kind,
          'kind',
          LocalVaultErrorKind.keyUnavailable,
        ),
      ),
    );

    expect(executorCalled, isFalse);
    expect(await file.readAsBytes(), sentinel);
  });

  test('empty PRAGMA cipher_version fails with cipherMissing and preserves sentinel file contents', () async {
    final file = File('${tempDir.path}/smartfinance.sqlite');
    final sentinel = <int>[42, 43, 44, 45];
    await file.writeAsBytes(sentinel, flush: true);

    final syntheticKey = 'fedcba9876543210' * 4;
    final store = _MemoryVaultKeyStore({keyName: syntheticKey});
    late _CloseTrackingExecutor tracked;

    await expectLater(
      openLocalVault(
        keyStore: store,
        resolveFile: () async => file,
        isAndroid: () => true,
        prepareCipher: () async {},
        openExecutor: (_, setup) {
          tracked = _CloseTrackingExecutor(
            NativeDatabase.memory(
              setup: (_) =>
                  setup(_FakeVaultRawDatabase(cipherVersionRows: const [])),
            ),
          );
          return tracked;
        },
      ),
      throwsA(
        isA<LocalVaultException>().having(
          (e) => e.kind,
          'kind',
          LocalVaultErrorKind.cipherMissing,
        ),
      ),
    );

    expect(tracked.closed, isTrue);
    expect(await file.readAsBytes(), sentinel);

    // Also verify against real host sqlite3 (without SQLCipher): PRAGMA cipher_version is empty.
    late _CloseTrackingExecutor realSqliteTracked;
    await expectLater(
      openLocalVault(
        keyStore: store,
        resolveFile: () async => file,
        isAndroid: () => true,
        prepareCipher: () async {},
        openExecutor: (_, setup) {
          realSqliteTracked = _CloseTrackingExecutor(
            NativeDatabase.memory(
              setup: (rawDb) => setup(_RealSqliteVaultRawDb(rawDb)),
            ),
          );
          return realSqliteTracked;
        },
      ),
      throwsA(
        isA<LocalVaultException>().having(
          (e) => e.kind,
          'kind',
          LocalVaultErrorKind.cipherMissing,
        ),
      ),
    );

    expect(realSqliteTracked.closed, isTrue);
    expect(await file.readAsBytes(), sentinel);
  });

  test('unrelated I/O failure fails with distinct ioError', () async {
    final file = File('${tempDir.path}/smartfinance.sqlite');
    final syntheticKey = 'abcdef0123456789' * 4;
    final store = _MemoryVaultKeyStore({keyName: syntheticKey});

    await expectLater(
      openLocalVault(
        keyStore: store,
        resolveFile: () async => file,
        isAndroid: () => true,
        prepareCipher: () async {},
        openExecutor: (_, _) => throw const FileSystemException('disk full'),
      ),
      throwsA(
        isA<LocalVaultException>().having(
          (e) => e.kind,
          'kind',
          LocalVaultErrorKind.ioError,
        ),
      ),
    );

    late _CloseTrackingExecutor tracked;
    await expectLater(
      openLocalVault(
        keyStore: store,
        resolveFile: () async => file,
        isAndroid: () => true,
        prepareCipher: () async {},
        openExecutor: (_, setup) {
          tracked = _CloseTrackingExecutor(
            NativeDatabase.memory(
              setup: (_) => setup(
                _FakeVaultRawDatabase(
                  onKeyedRead: (_) {
                    throw SqliteException(10, 'disk I/O error');
                  },
                ),
              ),
            ),
          );
          return tracked;
        },
      ),
      throwsA(
        isA<LocalVaultException>().having(
          (e) => e.kind,
          'kind',
          LocalVaultErrorKind.ioError,
        ),
      ),
    );
    expect(tracked.closed, isTrue);
  });

  test('synthetic key never appears in LocalVaultException, AsyncError, or captured logs', () async {
    final file = File('${tempDir.path}/smartfinance.sqlite');
    await file.writeAsBytes(const [1, 2, 3], flush: true);

    const syntheticKey =
        '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';
    final store = _MemoryVaultKeyStore({keyName: syntheticKey});
    final capturedLogs = <String>[];
    final originalDebugPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) capturedLogs.add(message);
    };
    addTearDown(() => debugPrint = originalDebugPrint);

    final container = ProviderContainer(
      overrides: [
        localVaultOpenerProvider.overrideWithValue(
          () => openLocalVault(
            keyStore: store,
            resolveFile: () async => file,
            isAndroid: () => true,
            prepareCipher: () async {},
            openExecutor: (_, setup) => NativeDatabase.memory(
              setup: (_) => setup(
                _FakeVaultRawDatabase(
                  onExecute: (sql) {
                    // Even if the underlying driver leaks the SQL statement in its exception,
                    // LocalVaultException and provider errors must not expose the key.
                    throw SqliteException(
                      26,
                      'file is not a database',
                      null,
                      sql,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    Object? caught;
    await runZoned(
      () async {
        try {
          await container.read(localDatabaseProvider.future);
        } catch (error) {
          caught = error;
        }
      },
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, line) => capturedLogs.add(line),
      ),
    );

    expect(caught, isA<LocalVaultException>());
    expect(caught.toString(), isNot(contains(syntheticKey)));
    final providerState = container.read(localDatabaseProvider);
    expect(providerState, isA<AsyncError<dynamic>>());
    expect(providerState.error.toString(), isNot(contains(syntheticKey)));
    expect(providerState.stackTrace.toString(), isNot(contains(syntheticKey)));
    expect(capturedLogs.join('\n'), isNot(contains(syntheticKey)));
  });

  test('localDatabaseProvider enters AsyncError state on failed open without downstream query', () async {
    final file = File('${tempDir.path}/smartfinance.sqlite');
    await file.writeAsBytes(const [7, 7, 7], flush: true);
    final store = _MemoryVaultKeyStore();

    final container = ProviderContainer(
      overrides: [
        localVaultOpenerProvider.overrideWithValue(
          () => openLocalVault(
            keyStore: store,
            resolveFile: () async => file,
            isAndroid: () => true,
            prepareCipher: () async {},
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(localDatabaseProvider.future),
      throwsA(
        isA<LocalVaultException>().having(
          (e) => e.kind,
          'kind',
          LocalVaultErrorKind.keyUnavailable,
        ),
      ),
    );

    final state = container.read(localDatabaseProvider);
    expect(state.hasError, isTrue);
    expect(state, isA<AsyncError<dynamic>>());
    expect(
      (state as AsyncError<dynamic>).error,
      isA<LocalVaultException>().having(
        (e) => e.kind,
        'kind',
        LocalVaultErrorKind.keyUnavailable,
      ),
    );
  });

  test('concurrent openLocalVault calls on absent file serialize key generation without overwriting', () async {
    final previousWarnSetting =
        driftRuntimeOptions.dontWarnAboutMultipleDatabases;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(
      () => driftRuntimeOptions.dontWarnAboutMultipleDatabases =
          previousWarnSetting,
    );

    final file = File('${tempDir.path}/smartfinance.sqlite');
    final store = _MemoryVaultKeyStore();
    final keysSeen = <String>[];

    Future<dynamic> openOnce() => openLocalVault(
      keyStore: store,
      resolveFile: () async => file,
      isAndroid: () => true,
      prepareCipher: () async {},
      openExecutor: (_, setup) => NativeDatabase.memory(
        setup: (_) => setup(
          _FakeVaultRawDatabase(
            onExecute: (sql) {
              keysSeen.add(sql);
            },
          ),
        ),
      ),
    );

    final results = await Future.wait([openOnce(), openOnce()]);
    addTearDown(() async {
      for (final db in results) {
        await (db as dynamic).close();
      }
    });

    expect(store.writeCount, 1);
    expect(store.values[keyName], matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(keysSeen, hasLength(2));
    expect(keysSeen[0], keysSeen[1]);
  });

  test('cipher preparation platform failures report cipherMissing', () async {
    await expectLater(
      openLocalVault(
        isAndroid: () => true,
        prepareCipher: () async => throw PlatformException(code: 'cipher'),
      ),
      throwsA(
        isA<LocalVaultException>().having(
          (e) => e.kind,
          'kind',
          LocalVaultErrorKind.cipherMissing,
        ),
      ),
    );
  });

  test('secure store platform failures report keyUnavailable', () async {
    await expectLater(
      openLocalVault(
        isAndroid: () => true,
        prepareCipher: () async {},
        resolveFile: () async => File('${tempDir.path}/missing.sqlite'),
        keyStore: _FailingVaultKeyStore(),
      ),
      throwsA(
        isA<LocalVaultException>().having(
          (e) => e.kind,
          'kind',
          LocalVaultErrorKind.keyUnavailable,
        ),
      ),
    );
  });

  test('retained setup cannot reuse key after opening', () async {
    late void Function(VaultRawDatabase) setupAgain;
    final db = await openLocalVault(
      keyStore: _MemoryVaultKeyStore(),
      resolveFile: () async => File('${tempDir.path}/custody.sqlite'),
      isAndroid: () => true,
      prepareCipher: () async {},
      openExecutor: (_, setup) {
        setupAgain = setup;
        return NativeDatabase.memory(
          setup: (_) => setup(_FakeVaultRawDatabase()),
        );
      },
    );
    await db.close();
    expect(
      () => setupAgain(_FakeVaultRawDatabase()),
      throwsA(
        isA<LocalVaultException>().having(
          (e) => e.kind,
          'kind',
          LocalVaultErrorKind.keyUnavailable,
        ),
      ),
    );
  });

  test('openLocalVault writes app_settings row, closes, and reopens on same file preserving v3 schema without overwriting key', () async {
    final file = File('${tempDir.path}/reopen_vault.sqlite');
    final store = _MemoryVaultKeyStore();
    final bytes = List<int>.generate(32, (i) => (i * 7 + 3) & 0xff);
    final expectedHex = bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    final firstSql = <String>[];

    final db1 = await openLocalVault(
      keyStore: store,
      resolveFile: () async => file,
      isAndroid: () => true,
      prepareCipher: () async {},
      random: _FixedByteRandom(bytes),
      openExecutor: (target, setup) => NativeDatabase(
        target,
        setup: (rawDb) => setup(_FileBackedCipherStubRawDb(rawDb, firstSql)),
      ),
    );
    expect(db1.schemaVersion, 3);
    final v1 = await db1.customSelect('PRAGMA user_version').getSingle();
    expect(v1.read<int>('user_version'), 3);
    await SettingsRepository(db1).writeSetting('vault_smoke_test', 'persisted');
    await db1.close();

    expect(await file.exists(), isTrue);
    expect(store.writeCount, 1);
    expect(store.values[keyName], expectedHex);

    final secondSql = <String>[];
    final db2 = await openLocalVault(
      keyStore: store,
      resolveFile: () async => file,
      isAndroid: () => true,
      prepareCipher: () async {},
      openExecutor: (target, setup) => NativeDatabase(
        target,
        setup: (rawDb) => setup(_FileBackedCipherStubRawDb(rawDb, secondSql)),
      ),
    );
    addTearDown(db2.close);

    expect(store.writeCount, 1);
    expect(store.values[keyName], expectedHex);
    expect(firstSql, [
      'PRAGMA key = "x\'$expectedHex\'"',
      'PRAGMA cipher_version',
      'SELECT count(*) FROM sqlite_master',
    ]);
    expect(secondSql, firstSql);

    final v2 = await db2.customSelect('PRAGMA user_version').getSingle();
    expect(v2.read<int>('user_version'), 3);
    expect(
      await SettingsRepository(db2).readSetting('vault_smoke_test'),
      'persisted',
    );
    final taxonomyCount = await db2
        .customSelect('SELECT count(*) AS c FROM taxonomy_categories')
        .getSingle();
    expect(taxonomyCount.read<int>('c'), 62);
  });
}

class _FailingVaultKeyStore implements VaultKeyStore {
  @override
  Future<String?> read(String key) async =>
      throw PlatformException(code: 'store');
  @override
  Future<void> write(String key, String value) async {}
  @override
  Future<void> delete(String key) async {}
}
