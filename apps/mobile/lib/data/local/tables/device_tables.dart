import 'package:drift/drift.dart';

@TableIndex.sql(
  "CREATE UNIQUE INDEX accounts_identity ON accounts (bank_id, kind, last4) WHERE deleted_at IS NULL AND last4 IS NOT NULL",
)
@TableIndex.sql(
  "CREATE UNIQUE INDEX accounts_primary ON accounts (is_primary) WHERE deleted_at IS NULL AND is_primary = 1",
)
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get kind => text()();
  TextColumn get bankId => text().nullable()();
  TextColumn get senderId => text().nullable()();
  TextColumn get alias => text().withDefault(const Constant(''))();
  TextColumn get bin6 => text().nullable()();
  TextColumn get last4 => text().nullable()();
  TextColumn get maskedNumber => text().nullable()();
  TextColumn get colorToken => text().withDefault(const Constant('ink'))();
  IntColumn get isPrimary => integer().withDefault(const Constant(0))();
  IntColumn get isAutoDiscovered => integer().withDefault(const Constant(0))();
  TextColumn get currency => text().withDefault(const Constant('IRR'))();
  IntColumn get initialBalanceMinor =>
      integer().withDefault(const Constant(0))();
  IntColumn get reportedBalanceMinor => integer().nullable()();
  IntColumn get reportedBalanceAt => integer().nullable()();
  IntColumn get lastMessageAt => integer().nullable()();
  IntColumn get archivedAt => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (length(alias) <= 64)",
    "CHECK (length(last4) = 4)",
    "CHECK (length(bin6) = 6)",
    "CHECK (kind <> 'cash' OR (bin6 IS NULL AND last4 IS NULL AND masked_number IS NULL))",
    "CHECK (kind IN ('card', 'deposit', 'cash'))",
  ];
}

@TableIndex.sql(
  "CREATE INDEX transactions_recent ON transactions (occurred_at DESC) WHERE deleted_at IS NULL",
)
@TableIndex.sql(
  "CREATE INDEX transactions_by_account ON transactions (account_id, occurred_at DESC)",
)
@TableIndex.sql(
  "CREATE INDEX transactions_by_category ON transactions (category_id, occurred_at)",
)
@TableIndex.sql(
  "CREATE INDEX transactions_review ON transactions (status) WHERE status = 'needs_review'",
)
@TableIndex.sql(
  "CREATE INDEX transactions_merchant ON transactions (merchant_key)",
)
@TableIndex.sql(
  "CREATE UNIQUE INDEX transactions_fingerprint ON transactions (fingerprint) WHERE deleted_at IS NULL",
)
class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().nullable().references(Accounts, #id)();
  IntColumn get occurredAt => integer()();
  IntColumn get capturedAt => integer()();
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().withDefault(const Constant('IRR'))();
  TextColumn get direction => text()();
  TextColumn get type => text()();
  TextColumn get merchantText => text().nullable()();
  TextColumn get merchantKey => text().nullable()();
  TextColumn get counterpartyName => text().nullable()();
  TextColumn get referenceCode => text().nullable()();
  TextColumn get categoryId =>
      text().nullable().references(TaxonomyCategories, #id)();
  TextColumn get userCategoryId =>
      text().nullable().references(UserCategories, #id)();
  TextColumn get classLevel => text().withDefault(const Constant('none'))();
  RealColumn get confidence => real().nullable()();
  TextColumn get modelId => text().nullable()();
  TextColumn get promptVersion => text().nullable()();
  TextColumn get alternativesJson => text().nullable()();
  TextColumn get status => text()();
  TextColumn get source => text()();
  TextColumn get fingerprint => text()();
  TextColumn get transferGroupId => text().nullable()();
  IntColumn get isInternalTransfer =>
      integer().withDefault(const Constant(0))();
  IntColumn get isExcluded => integer().withDefault(const Constant(0))();
  IntColumn get isBusiness => integer().withDefault(const Constant(0))();
  TextColumn get note => text().nullable()();
  IntColumn get balanceAfterMinor => integer().nullable()();
  TextColumn get rawMessageId => text().nullable().references(
    RawMessages,
    #id,
    onDelete: KeyAction.setNull,
  )();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (amount_minor >= 0 AND (amount_minor > 0 OR (type = 'other' AND status = 'needs_review')))",
    "CHECK (confidence BETWEEN 0 AND 1)",
    "CHECK (length(note) <= 500)",
    "CHECK (direction IN ('debit', 'credit'))",
    "CHECK (type IN ('purchase', 'transfer_in', 'transfer_out', 'atm', 'fee', 'salary', 'refund', 'other'))",
    "CHECK (class_level IN ('user_rule', 'deterministic', 'dictionary', 'cache', 'retrieval', 'llm', 'manual', 'none'))",
    "CHECK (status IN ('auto', 'needs_review', 'confirmed'))",
    "CHECK (source IN ('sms', 'notification', 'manual'))",
  ];
}

class TransactionSplits extends Table {
  TextColumn get id => text()();
  TextColumn get transactionId =>
      text().references(Transactions, #id, onDelete: KeyAction.cascade)();
  TextColumn get categoryId => text().references(TaxonomyCategories, #id)();
  TextColumn get userCategoryId =>
      text().nullable().references(UserCategories, #id)();
  IntColumn get amountMinor => integer()();
  IntColumn get isBusiness => integer()();
  TextColumn get note => text().nullable()();
  IntColumn get sortOrder => integer()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get version => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (amount_minor > 0)",
    "CHECK (length(note) <= 128)",
  ];
}

class TaxonomyVersions extends Table {
  IntColumn get version => integer()();
  IntColumn get publishedAt => integer()();
  TextColumn get idMappingJson => text()();

  @override
  Set<Column> get primaryKey => {version};
}

@DataClassName('TaxonomyCategory')
class TaxonomyCategories extends Table {
  TextColumn get id => text()();
  TextColumn get parentId =>
      text().nullable().references(TaxonomyCategories, #id)();
  IntColumn get taxonomyVersion =>
      integer().references(TaxonomyVersions, #version)();
  TextColumn get labelFa => text()();
  TextColumn get labelEn => text()();
  TextColumn get descriptionFa => text().nullable()();
  TextColumn get icon => text()();
  TextColumn get colorToken => text()();
  TextColumn get kind => text()();
  IntColumn get sortOrder => integer()();
  IntColumn get isActive => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (kind IN ('expense', 'income', 'transfer', 'neutral', 'any'))",
  ];
}

@TableIndex.sql(
  "CREATE UNIQUE INDEX user_categories_name ON user_categories (parent_category_id, name) WHERE deleted_at IS NULL",
)
@DataClassName('UserCategory')
class UserCategories extends Table {
  TextColumn get id => text()();
  TextColumn get parentCategoryId =>
      text().references(TaxonomyCategories, #id)();
  TextColumn get name => text()();
  TextColumn get icon => text().nullable()();
  TextColumn get colorToken => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ["CHECK (length(name) <= 64)"];
}

@TableIndex.sql(
  "CREATE UNIQUE INDEX rules_active_merchant ON rules (merchant_key) WHERE deleted_at IS NULL AND is_active = 1",
)
@DataClassName('Rule')
class Rules extends Table {
  TextColumn get id => text()();
  TextColumn get merchantKey => text()();
  TextColumn get categoryId => text().references(TaxonomyCategories, #id)();
  TextColumn get userCategoryId =>
      text().nullable().references(UserCategories, #id)();
  TextColumn get origin => text()();
  IntColumn get priority => integer().withDefault(const Constant(100))();
  IntColumn get isActive => integer().withDefault(const Constant(1))();
  IntColumn get hitCount => integer().nullable()();
  IntColumn get lastHitAt => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (origin IN ('user', 'learned'))",
  ];
}

class RawMessages extends Table {
  TextColumn get id => text()();
  TextColumn get contentHash => text().unique()();
  TextColumn get channel => text()();
  TextColumn get sender => text()();
  TextColumn get body => text().nullable()();
  IntColumn get receivedAt => integer()();
  TextColumn get parseStatus => text()();
  TextColumn get templateId => text().nullable()();
  IntColumn get bundleVersion =>
      integer().nullable().references(TemplateBundles, #version)();
  IntColumn get purgeAfter => integer()();
  IntColumn get purgedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (channel IN ('sms', 'notification'))",
    "CHECK (parse_status IN ('pending', 'parsed', 'fallback', 'ignored', 'failed'))",
  ];
}

@TableIndex.sql(
  "CREATE UNIQUE INDEX template_bundles_active ON template_bundles (is_active) WHERE is_active = 1",
)
class TemplateBundles extends Table {
  IntColumn get version => integer()();
  IntColumn get taxonomyVersion => integer()();
  TextColumn get bundleJson => text()();
  TextColumn get signature => text()();
  TextColumn get keyId => text()();
  IntColumn get verifiedAt => integer()();
  IntColumn get isActive => integer()();

  @override
  Set<Column> get primaryKey => {version};
}

class MerchantDictionary extends Table {
  TextColumn get merchantKey => text()();
  TextColumn get displayNameFa => text()();
  TextColumn get categoryId => text().references(TaxonomyCategories, #id)();
  IntColumn get dictionaryVersion => integer()();
  TextColumn get aliasesJson => text()();

  @override
  Set<Column> get primaryKey => {merchantKey};
}

class PendingClassifications extends Table {
  TextColumn get transactionId =>
      text().references(Transactions, #id, onDelete: KeyAction.cascade)();
  TextColumn get scrubbedMerchantText => text()();
  IntColumn get amountBucket => integer()();
  IntColumn get attempts => integer()();
  IntColumn get nextAttemptAt => integer()();
  TextColumn get jobId => text().nullable()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {transactionId};
}

@TableIndex.sql(
  "CREATE UNIQUE INDEX crypto_wallets_address ON crypto_wallets (chain, network, address) WHERE deleted_at IS NULL",
)
@DataClassName('CryptoWallet')
class CryptoWallets extends Table {
  TextColumn get id => text()();
  TextColumn get chain => text()();
  TextColumn get network => text()();
  TextColumn get address => text()();
  TextColumn get addressFormat => text().nullable()();
  TextColumn get label => text()();
  IntColumn get lastSyncedAt => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (length(label) <= 64)",
    "CHECK (chain IN ('evm', 'bitcoin', 'tron'))",
    "CHECK (network IN ('ethereum', 'arbitrum', 'polygon', 'bsc', 'bitcoin', 'tron'))",
    "CHECK (address_format IN ('p2wpkh', 'p2tr', 'p2sh', 'p2pkh', 'eoa', 'trc20'))",
  ];
}

@DataClassName('CryptoAsset')
class CryptoAssets extends Table {
  TextColumn get id => text()();
  TextColumn get walletId =>
      text().references(CryptoWallets, #id, onDelete: KeyAction.cascade)();
  TextColumn get symbol => text()();
  TextColumn get contractAddress => text().nullable()();
  TextColumn get balanceRaw => text()();
  IntColumn get decimals => integer()();
  IntColumn get priceIrrMinor => integer().nullable()();
  IntColumn get priceUsdCents => integer().nullable()();
  IntColumn get valueIrrMinor => integer().nullable()();
  IntColumn get valueUsdCents => integer().nullable()();
  IntColumn get valueOverflow => integer().withDefault(const Constant(0))();
  IntColumn get change24hBp => integer().nullable()();
  IntColumn get isStale => integer()();
  IntColumn get pricedAt => integer().nullable()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (length(balance_raw) > 0 AND balance_raw NOT GLOB '*[^0-9]*')",
  ];
}

class Notifications extends Table {
  TextColumn get id => text()();
  TextColumn get kind => text()();
  TextColumn get paramsJson => text()();
  TextColumn get targetRoute => text()();
  IntColumn get createdAt => integer()();
  IntColumn get readAt => integer().nullable()();
  IntColumn get dismissedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (kind IN ('budget_threshold', 'review_needed', 'income_received', 'template_updated', 'backup_completed', 'security'))",
  ];
}

class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {key};
}
