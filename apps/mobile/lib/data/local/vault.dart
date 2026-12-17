import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:drift/backends.dart' show QueryExecutor;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';
import 'package:sqlite3/sqlite3.dart' show Database;

import 'app_database.dart';

const _vaultKeyName = 'smartfinance.local_database_key';

/// Typed failure categories for [openLocalVault].
enum LocalVaultErrorKind { keyUnavailable, cipherMissing, ioError }

/// Typed failure emitted when the encrypted local vault cannot be opened.
///
/// Key material is never stored in or formatted into this exception.
class LocalVaultException implements Exception {
  const LocalVaultException(this.kind, [this.message]);

  final LocalVaultErrorKind kind;
  final String? message;

  @override
  String toString() => message == null
      ? 'LocalVaultException(${kind.name})'
      : 'LocalVaultException(${kind.name}: $message)';
}

/// Keystore abstraction used by [openLocalVault].
abstract interface class VaultKeyStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class _SecureVaultKeyStore implements VaultKeyStore {
  const _SecureVaultKeyStore();

  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Minimal raw SQLite handle exposed during `PRAGMA` key/cipher verification.
abstract interface class VaultRawDatabase {
  void execute(String sql);
  List<Map<String, Object?>> select(String sql);
}

class _SqliteVaultRawDatabase implements VaultRawDatabase {
  const _SqliteVaultRawDatabase(this._database);

  final Database _database;

  @override
  void execute(String sql) => _database.execute(sql);

  @override
  List<Map<String, Object?>> select(String sql) => _database.select(sql);
}

// Serializes key creation / open / shred within a single Dart isolate so
// concurrent callers (e.g. UI provider + in-isolate helpers) cannot race on
// initial key generation. Cross-process callers (WorkManager isolates) rely on
// Android Keystore / EncryptedSharedPreferences and SQLite file locking.
Future<void> _vaultLock = Future<void>.value();

Future<T> _synchronized<T>(Future<T> Function() action) {
  final previous = _vaultLock;
  final completer = Completer<void>();
  _vaultLock = completer.future;
  return previous.then((_) => action()).whenComplete(completer.complete);
}

Future<File> _vaultFile() async {
  final directory = await getApplicationSupportDirectory();
  return File('${directory.path}/smartfinance.sqlite');
}

Future<void> _prepareAndroidCipher() async {
  await applyWorkaroundToOpenSqlCipherOnOldAndroidVersions();
  open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
}

QueryExecutor _defaultExecutor(
  File file,
  void Function(VaultRawDatabase database) setup,
) {
  return NativeDatabase(
    file,
    setup: (database) => setup(_SqliteVaultRawDatabase(database)),
  );
}

LocalVaultException _mapOpenFailure(
  Object error, {
  LocalVaultErrorKind fallbackKind = LocalVaultErrorKind.ioError,
  String? fallbackMessage,
  bool keyStoreOperation = false,
}) {
  if (error is LocalVaultException) return error;
  if (keyStoreOperation && error is PlatformException) {
    return const LocalVaultException(
      LocalVaultErrorKind.keyUnavailable,
      'The local database key is unavailable.',
    );
  }
  if (error is SqliteException) {
    // SQLITE_NOTADB (26) / SQLITE_AUTH (23): wrong key or unreadable cipher header.
    if (error.resultCode == 26 || error.resultCode == 23) {
      return const LocalVaultException(
        LocalVaultErrorKind.keyUnavailable,
        'The local database key is incorrect or unavailable.',
      );
    }
    return const LocalVaultException(
      LocalVaultErrorKind.ioError,
      'Local vault database I/O failure.',
    );
  }
  if (error is FileSystemException || error is IOException) {
    return const LocalVaultException(
      LocalVaultErrorKind.ioError,
      'Local vault I/O failure.',
    );
  }
  return LocalVaultException(
    fallbackKind,
    fallbackMessage ??
        (fallbackKind == LocalVaultErrorKind.cipherMissing
            ? 'SQLCipher is unavailable.'
            : 'Local vault initialization failed.'),
  );
}

Future<T> _guardVaultOp<T>(
  Future<T> Function() action, {
  required LocalVaultErrorKind fallbackKind,
  String? fallbackMessage,
  bool keyStoreOperation = false,
}) async {
  try {
    return await action();
  } catch (error) {
    throw _mapOpenFailure(
      error,
      fallbackKind: fallbackKind,
      fallbackMessage: fallbackMessage,
      keyStoreOperation: keyStoreOperation,
    );
  }
}

Future<bool> localVaultExists() async => (await _vaultFile()).exists();

/// Destroys the local SQLCipher encryption key, app lock, and database files (017 crypto-shredding).
Future<void> shredLocalVault() {
  return _synchronized(() async {
    const store = _SecureVaultKeyStore();
    await store.delete(_vaultKeyName);
    await store.delete('sf_app_lock');
    final file = await _vaultFile();
    for (final path in [file.path, '${file.path}-wal', '${file.path}-shm']) {
      final target = File(path);
      if (await target.exists()) {
        await target.delete();
      }
    }
  });
}

/// Opens the encrypted device database. Call once and share the returned DB.
Future<AppDatabase> openLocalVault({
  @visibleForTesting VaultKeyStore? keyStore,
  @visibleForTesting Future<File> Function()? resolveFile,
  @visibleForTesting bool Function()? isAndroid,
  @visibleForTesting Future<void> Function()? prepareCipher,
  @visibleForTesting Random? random,
  @visibleForTesting
  QueryExecutor Function(
    File file,
    void Function(VaultRawDatabase database) setup,
  )?
  openExecutor,
}) async {
  if (!(isAndroid ?? () => Platform.isAndroid)()) {
    throw UnsupportedError('The local vault requires Android.');
  }

  return _synchronized(() async {
    await _guardVaultOp(
      () => (prepareCipher ?? _prepareAndroidCipher)(),
      fallbackKind: LocalVaultErrorKind.cipherMissing,
      fallbackMessage: 'SQLCipher is unavailable.',
    );

    final store = keyStore ?? const _SecureVaultKeyStore();
    final (file, exists) = await _guardVaultOp(
      () async {
        final resolved = await (resolveFile ?? _vaultFile)();
        return (resolved, await resolved.exists());
      },
      fallbackKind: LocalVaultErrorKind.ioError,
    );

    String? key = await _guardVaultOp(
      () => store.read(_vaultKeyName),
      keyStoreOperation: true,
      fallbackKind: LocalVaultErrorKind.ioError,
    );

    if (key == null) {
      if (exists) {
        throw const LocalVaultException(
          LocalVaultErrorKind.keyUnavailable,
          'The local database key is missing.',
        );
      }
      final csprng = random ?? Random.secure();
      final generatedKey = List.generate(
        32,
        (_) => csprng.nextInt(256),
      ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
      await _guardVaultOp(
        () => store.write(_vaultKeyName, generatedKey),
        keyStoreOperation: true,
        fallbackKind: LocalVaultErrorKind.ioError,
      );
      key = generatedKey;
    } else if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(key)) {
      throw const LocalVaultException(
        LocalVaultErrorKind.keyUnavailable,
        'The local database key is invalid.',
      );
    }

    AppDatabase? database;
    try {
      final executor = (openExecutor ?? _defaultExecutor)(
        file,
        (rawDb) {
          final keyForPragma = key;
          key = null;
          if (keyForPragma == null) {
            throw const LocalVaultException(LocalVaultErrorKind.keyUnavailable);
          }
          rawDb.execute('PRAGMA key = "x\'$keyForPragma\'"');
          if (rawDb.select('PRAGMA cipher_version').isEmpty) {
            throw const LocalVaultException(
              LocalVaultErrorKind.cipherMissing,
              'SQLCipher is unavailable.',
            );
          }
          rawDb.select('SELECT count(*) FROM sqlite_master');
        },
      );
      database = AppDatabase(executor);
      // Force Drift's lazy NativeDatabase setup and keyed read before resolving.
      await database.customSelect('SELECT count(*) FROM sqlite_master').get();
      return database;
    } catch (error) {
      if (database != null) {
        try {
          await database.close();
        } catch (_) {}
      }
      throw _mapOpenFailure(error);
    } finally {
      key = null;
    }
  });
}
