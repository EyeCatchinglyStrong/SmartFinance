import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

import '../../../features/privacy/domain/parse_stats.dart';
import '../../../features/privacy/domain/skeleton_candidate.dart';
import '../../../ingestion/classify/transaction_classifier.dart';
import '../../../ingestion/ledger/account_discovery.dart';
import '../../../ingestion/parse/fallback_parser.dart';
import '../../../ingestion/parse/normalizers.dart';
import '../../../ingestion/parse/pattern_lint.dart';
import '../../../ingestion/parse/template_engine.dart';
import '../../../ingestion/privacy/merchant_key.dart';
import '../../../ingestion/privacy/scrubber.dart';
import '../app_database.dart';
import 'account_repository.dart';
import 'raw_message_repository.dart';
import 'settings_repository.dart';
import 'transaction_repository.dart';

const _syntheticNotificationPackage = 'ir.smartfinance.notifyhelper';
const _syntheticNotificationBankPackage = 'com.pmb.mobile';
const _syntheticNotificationCapture =
    kDebugMode && bool.fromEnvironment('SYNTHETIC_NOTIFICATION_CAPTURE');

class IngestionRepository {
  IngestionRepository(this._db, Map<String, dynamic> catalog, this._classifier)
    : _templates = TemplateEngine(
        (catalog['templates'] as List).cast<Map<String, dynamic>>(),
      ),
      _banks = (catalog['banks'] as List).cast<Map<String, dynamic>>(),
      _ignores = [
        for (final item in (catalog['ignore'] as List? ?? const []))
          (
            bank: item['bank_id'] as String?,
            pattern: compileTemplatePattern(item['pattern'] as String),
            purge: item['purge_body'] == true,
          ),
      ],
      _scrubber = SmsScrubber(
        nameMarkers: (catalog['name_markers'] as List? ?? const [])
            .cast<String>(),
      ),
      _bundleVersion = (catalog['bundle_version'] as num?)?.toInt() ?? 1;

  final AppDatabase _db;
  final TemplateEngine _templates;
  final List<Map<String, dynamic>> _banks;
  final List<({String? bank, RegExp pattern, bool purge})> _ignores;
  final SmsScrubber _scrubber;
  final TransactionClassifier _classifier;
  final int _bundleVersion;

  bool get fallbackOnly => _bundleVersion == 0;

  // Short-lived in-memory merchant hints extracted from dynamic-OTP ("رمز پویا")
  // SMS messages (keyed by amountMinor, 10 min TTL). OTP codes are never read
  // or stored, and the raw OTP body is still purged by ignore rules.
  static final Map<int, ({String merchant, int expiresAt})> _otpMerchantHints =
      {};
  static final RegExp _otpHintPattern = RegExp(
    r'(?:بفرمایید\s+رمز\s*پویا|رمز\s*پویا)[^\n]*\n\s*(?:خرید|پرداخت)\s*\n\s*([^\n]+)\n\s*مبلغ\s*:\s*([0-9۰-۹,]+)\s*(?:ریال|ريال)',
  );
  static const int _otpHintTtlMs = 10 * 60 * 1000;

  void _captureOtpMerchantHint(String normalizedBody, int receivedAt) {
    final match = _otpHintPattern.firstMatch(normalizedBody);
    if (match == null) return;
    final rawMerchant = match.group(1)?.trim() ?? '';
    final rawAmount = (match.group(2) ?? '').replaceAll(',', '').trim();
    final amountMinor = int.tryParse(rawAmount);
    if (rawMerchant.isEmpty || amountMinor == null || amountMinor <= 0) return;
    final scrubbed = _scrubber.scrub(rawMerchant).trim();
    if (scrubbed.isEmpty) return;
    _otpMerchantHints.removeWhere((_, entry) => entry.expiresAt < receivedAt);
    _otpMerchantHints[amountMinor] = (
      merchant: scrubbed,
      expiresAt: receivedAt + _otpHintTtlMs,
    );
  }

  String _consumeOtpMerchantHint(int amountMinor, int receivedAt) {
    final hint = _otpMerchantHints[amountMinor];
    if (hint == null) return '';
    if (hint.expiresAt < receivedAt) {
      _otpMerchantHints.remove(amountMinor);
      return '';
    }
    _otpMerchantHints.remove(amountMinor);
    return hint.merchant;
  }

  List<String> get notificationPackages => [
    for (final bank in _banks) ...(bank['packages'] as List).cast<String>(),
    if (_bank(_syntheticNotificationPackage, 'notification') != null)
      _syntheticNotificationPackage,
  ];

  List<String> get smsSenders => [
    for (final bank in _banks) ...(bank['senders'] as List).cast<String>(),
  ];

  List<({String label, String sender})> get bankExamples => [
    for (final bank in _banks)
      if ((bank['senders'] as List).isNotEmpty)
        (
          label: (bank['label_fa'] ?? bank['bank_id']) as String,
          sender: (bank['senders'] as List).cast<String>().last,
        ),
  ];

  Future<int> historyCursor() => SettingsRepository(_db).smsHistoryCursor();

  Future<void> saveHistoryCursor(int id) =>
      SettingsRepository(_db).setSmsHistoryCursor(id);

  String? _bank(String sender, String channel) {
    var source = sender;
    if (channel == 'notification' && sender == _syntheticNotificationPackage) {
      if (!_syntheticNotificationCapture) return null;
      // Resolve fixture notifications against the signed Mellat catalog entry.
      source = _syntheticNotificationBankPackage;
    }
    final field = channel == 'sms' ? 'senders' : 'packages';
    for (final bank in _banks) {
      if ((bank[field] as List).cast<String>().any(
        (entry) => channel == 'sms'
            ? entry.trim().toLowerCase() == source.trim().toLowerCase()
            : entry == source,
      )) {
        return bank['bank_id'] as String;
      }
    }
    return null;
  }

  /// A true result means the native copy can be acknowledged after commit.
  Future<bool> processInboxItem({
    required String id,
    required String channel,
    required String sender,
    required String body,
    required int receivedAt,
  }) async {
    final settings = SettingsRepository(_db);
    final retryKey = 'inbox_retries:$id';
    try {
      await _db.transaction(() async {
        final retry = await settings.readSetting(retryKey);
        final existing = await (_db.select(
          _db.rawMessages,
        )..where((row) => row.id.equals(id))).getSingleOrNull();
        // An ack can be interrupted after a successful or terminal commit.
        if (existing != null &&
            existing.parseStatus != 'pending' &&
            retry == null) {
          return;
        }
        await ingest(
          id: id,
          channel: channel,
          sender: sender,
          body: body,
          receivedAt: receivedAt,
        );
        if (retry != null) await settings.writeSetting(retryKey, null);
      });
      return true;
    } on Object {
      // Record the failure only after rollback, including a failed COMMIT.
      // Keep database errors (which may contain bound values) out of logs.
      return _db.transaction(() async {
        final raw = RawMessageRepository(_db);
        final rawId = await raw.insertIfNew(
          channel,
          sender,
          body,
          receivedAt,
          id: id,
        );
        final row = await (_db.select(
          _db.rawMessages,
        )..where((row) => row.id.equals(rawId))).getSingle();
        final retries = int.parse(await settings.readSetting(retryKey) ?? '0');
        // A foreground drain and the background worker can race on the same item.
        if (row.parseStatus != 'pending' &&
            !(row.parseStatus == 'failed' && retries > 0)) {
          return true;
        }
        await raw.markParsed(rawId, status: 'failed');
        final normalized = normalizeDigits(body);
        if (_ignores.any(
          (rule) => rule.purge && rule.pattern.hasMatch(normalized),
        )) {
          await (_db.update(
            _db.rawMessages,
          )..where((row) => row.id.equals(rawId))).write(
            RawMessagesCompanion(
              body: const Value(null),
              purgedAt: Value(receivedAt),
            ),
          );
        }
        final exhausted = retries >= 5;
        await settings.writeSetting(
          retryKey,
          exhausted ? null : '${retries + 1}',
        );
        return exhausted;
      });
    }
  }

  /// Stores raw input locally and commits classification and ledger changes together.
  Future<String?> ingest({
    required String id,
    required String sender,
    required String body,
    required int receivedAt,
    String channel = 'sms',
  }) {
    if (body.length > 4096) return Future.value(null);
    var bank = _bank(sender, channel);
    TemplateMatch? matched;
    if (bank == null && channel == 'sms') {
      final normalizedForIgnore = normalizeDigits(body);
      for (final ignore in _ignores) {
        if (ignore.pattern.hasMatch(normalizedForIgnore)) {
          _captureOtpMerchantHint(normalizedForIgnore, receivedAt);
          return Future.value(null);
        }
      }
      for (final entry in _banks) {
        final candidateBank = entry['bank_id'] as String;
        final attempt = _templates.parse(
          body,
          bankId: candidateBank,
          channel: channel,
        );
        if (attempt != null) {
          bank = candidateBank;
          matched = attempt;
          break;
        }
      }
    }
    if (bank == null) return Future.value(null);
    final resolvedBank = bank;
    return _db.transaction(() async {
      final raw = RawMessageRepository(_db);
      final rawId = await raw.insertIfNew(
        channel,
        sender,
        body,
        receivedAt,
        id: id,
      );
      final message = await (_db.select(
        _db.rawMessages,
      )..where((row) => row.id.equals(rawId))).getSingle();
      if (message.parseStatus != 'pending' && message.parseStatus != 'failed') {
        return null;
      }

      final normalized = normalizeDigits(body);
      for (final ignore in _ignores) {
        if ((ignore.bank == null || ignore.bank == resolvedBank) &&
            ignore.pattern.hasMatch(normalized)) {
          _captureOtpMerchantHint(normalized, receivedAt);
          await raw.markParsed(rawId, status: 'ignored');
          if (ignore.purge) {
            await (_db.update(
              _db.rawMessages,
            )..where((row) => row.id.equals(rawId))).write(
              RawMessagesCompanion(
                body: const Value(null),
                purgedAt: Value(receivedAt),
              ),
            );
          }
          return null;
        }
      }

      final parsed =
          matched ??
          _templates.parse(body, bankId: resolvedBank, channel: channel);
      final fallback = parsed == null
          ? const FallbackParser().parse(body)
          : null;
      if (parsed == null && fallback == null) {
        await raw.markParsed(rawId, status: 'failed');
        return null;
      }

      final fields = parsed?.fields ?? const <String, String>{};
      final last4 = fields['last4'];
      final accountId = await AccountDiscovery(AccountRepository(_db)).resolve(
        accountId: '$id-account',
        templateBankId: resolvedBank,
        sender: sender,
        last4: last4,
      );
      final amount = parsed?.amountMinor ?? fallback!.amountMinor;
      final direction = parsed?.direction ?? fallback!.direction;
      final type = parsed?.type ?? fallback!.type;
      var merchant = _scrubber.scrub(
        fields['merchant'] ?? '',
        counterparty: fields['counterparty'],
      );
      if (merchant.isEmpty && direction == 'debit') {
        merchant = _consumeOtpMerchantHint(amount, receivedAt);
      }
      final key = merchantKey(merchant);
      final result = await _classifier.classify(
        CapturedTxnDraft(
          direction: direction,
          type: type,
          amountMinor: amount,
          merchantText: merchant,
          merchantKey: key,
          categoryHint: parsed?.categoryHint,
        ),
      );
      final transactionId = await TransactionRepository(_db).insertCaptured(
        TransactionsCompanion.insert(
          id: '$id-txn',
          occurredAt: receivedAt,
          capturedAt: receivedAt,
          amountMinor: amount,
          direction: direction,
          type: type,
          accountId: Value(accountId),
          merchantText: Value(merchant),
          merchantKey: Value(key),
          counterpartyName: Value(fields['counterparty']),
          referenceCode: Value(fields['reference']),
          categoryId: Value(result.categoryId),
          classLevel: Value(result.level.storageValue),
          confidence: Value(result.confidence),
          modelId: Value(result.modelId),
          promptVersion: Value(result.promptVersion),
          status: result.status.storageValue,
          source: channel,
          fingerprint: '',
          balanceAfterMinor: Value(parsed?.balanceAfterMinor),
          rawMessageId: Value(rawId),
          createdAt: receivedAt,
          updatedAt: receivedAt,
        ),
        sender: sender,
        last4: last4 ?? '',
      );
      if (result.enqueueCloud &&
          merchant.isNotEmpty &&
          transactionId == '$id-txn') {
        await _db
            .into(_db.pendingClassifications)
            .insert(
              PendingClassificationsCompanion.insert(
                transactionId: transactionId,
                scrubbedMerchantText: merchant,
                amountBucket: amount.toString().length - 1,
                attempts: 0,
                nextAttemptAt: receivedAt,
                createdAt: receivedAt,
              ),
            );
      }
      await raw.markParsed(
        rawId,
        status: parsed == null ? 'fallback' : 'parsed',
        templateId: parsed?.templateId,
      );
      final settings = SettingsRepository(_db);
      final day = _dayIso(receivedAt);
      final stats = ParseStatsTracker(settings);
      if (parsed != null) {
        await stats.record(
          day: day,
          templateId: parsed.templateId,
          matched: 1,
        );
      } else {
        await stats.record(day: day, templateId: resolvedBank, fallback: 1);
        if (!fallbackOnly && await settings.skeletonUploadConsent()) {
          final candidate = SkeletonCandidateDetector.detect(
            senderId: sender,
            body: body,
            bundleVersion: _bundleVersion,
            scrubber: _scrubber,
            bankId: resolvedBank,
          );
          if (candidate != null) {
            await SkeletonCandidateStore(settings).enqueue(candidate);
          }
        }
      }
      return transactionId;
    });
  }

  static String _dayIso(int millis) {
    final utc = DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
    final y = utc.year.toString().padLeft(4, '0');
    final m = utc.month.toString().padLeft(2, '0');
    final d = utc.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
