import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';

import 'app_database.dart';

Future<File> _vaultFile() async {
  final directory = await getApplicationSupportDirectory();
  return File('${directory.path}/smartfinance.sqlite');
}

Future<bool> localVaultExists() async => (await _vaultFile()).exists();

/// Destroys the local SQLCipher encryption key, app lock, and database files (017 crypto-shredding).
Future<void> shredLocalVault() async {
  const storage = FlutterSecureStorage();
  await storage.delete(key: 'smartfinance.local_database_key');
  await storage.delete(key: 'sf_app_lock');
  final file = await _vaultFile();
  for (final path in [file.path, '${file.path}-wal', '${file.path}-shm']) {
    final target = File(path);
    if (await target.exists()) {
      await target.delete();
    }
  }
}

/// Opens the encrypted device database. Call once and share the returned DB.
Future<AppDatabase> openLocalVault() async {
  if (!Platform.isAndroid) {
    throw UnsupportedError('The local vault requires Android.');
  }
  await applyWorkaroundToOpenSqlCipherOnOldAndroidVersions();
  open.overrideFor(OperatingSystem.android, openCipherOnAndroid);

  const storage = FlutterSecureStorage();
  const keyName = 'smartfinance.local_database_key';
  final file = await _vaultFile();
  var key = await storage.read(key: keyName);
  if (key == null) {
    if (await file.exists()) {
      throw StateError('The local database key is missing.');
    }
    final random = Random.secure();
    key = List.generate(
      32,
      (_) => random.nextInt(256),
    ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    await storage.write(key: keyName, value: key);
  }
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(key)) {
    throw StateError('The local database key is invalid.');
  }
  final databaseKey = key;
  return AppDatabase(
    NativeDatabase(
      file,
      setup: (database) {
        database.execute('PRAGMA key = "x\'$databaseKey\'"');
        if (database.select('PRAGMA cipher_version').isEmpty) {
          throw StateError('SQLCipher is unavailable.');
        }
        database.select('SELECT count(*) FROM sqlite_master');
      },
    ),
  );
}
