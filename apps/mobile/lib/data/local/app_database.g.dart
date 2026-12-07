// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $AccountsTable extends Accounts with TableInfo<$AccountsTable, Account> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bankIdMeta = const VerificationMeta('bankId');
  @override
  late final GeneratedColumn<String> bankId = GeneratedColumn<String>(
    'bank_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _senderIdMeta = const VerificationMeta(
    'senderId',
  );
  @override
  late final GeneratedColumn<String> senderId = GeneratedColumn<String>(
    'sender_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _aliasMeta = const VerificationMeta('alias');
  @override
  late final GeneratedColumn<String> alias = GeneratedColumn<String>(
    'alias',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _bin6Meta = const VerificationMeta('bin6');
  @override
  late final GeneratedColumn<String> bin6 = GeneratedColumn<String>(
    'bin6',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _last4Meta = const VerificationMeta('last4');
  @override
  late final GeneratedColumn<String> last4 = GeneratedColumn<String>(
    'last4',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _maskedNumberMeta = const VerificationMeta(
    'maskedNumber',
  );
  @override
  late final GeneratedColumn<String> maskedNumber = GeneratedColumn<String>(
    'masked_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorTokenMeta = const VerificationMeta(
    'colorToken',
  );
  @override
  late final GeneratedColumn<String> colorToken = GeneratedColumn<String>(
    'color_token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ink'),
  );
  static const VerificationMeta _isPrimaryMeta = const VerificationMeta(
    'isPrimary',
  );
  @override
  late final GeneratedColumn<int> isPrimary = GeneratedColumn<int>(
    'is_primary',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isAutoDiscoveredMeta = const VerificationMeta(
    'isAutoDiscovered',
  );
  @override
  late final GeneratedColumn<int> isAutoDiscovered = GeneratedColumn<int>(
    'is_auto_discovered',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('IRR'),
  );
  static const VerificationMeta _initialBalanceMinorMeta =
      const VerificationMeta('initialBalanceMinor');
  @override
  late final GeneratedColumn<int> initialBalanceMinor = GeneratedColumn<int>(
    'initial_balance_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _reportedBalanceMinorMeta =
      const VerificationMeta('reportedBalanceMinor');
  @override
  late final GeneratedColumn<int> reportedBalanceMinor = GeneratedColumn<int>(
    'reported_balance_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reportedBalanceAtMeta = const VerificationMeta(
    'reportedBalanceAt',
  );
  @override
  late final GeneratedColumn<int> reportedBalanceAt = GeneratedColumn<int>(
    'reported_balance_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastMessageAtMeta = const VerificationMeta(
    'lastMessageAt',
  );
  @override
  late final GeneratedColumn<int> lastMessageAt = GeneratedColumn<int>(
    'last_message_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _archivedAtMeta = const VerificationMeta(
    'archivedAt',
  );
  @override
  late final GeneratedColumn<int> archivedAt = GeneratedColumn<int>(
    'archived_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    bankId,
    senderId,
    alias,
    bin6,
    last4,
    maskedNumber,
    colorToken,
    isPrimary,
    isAutoDiscovered,
    currency,
    initialBalanceMinor,
    reportedBalanceMinor,
    reportedBalanceAt,
    lastMessageAt,
    archivedAt,
    createdAt,
    updatedAt,
    deletedAt,
    version,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Account> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('bank_id')) {
      context.handle(
        _bankIdMeta,
        bankId.isAcceptableOrUnknown(data['bank_id']!, _bankIdMeta),
      );
    }
    if (data.containsKey('sender_id')) {
      context.handle(
        _senderIdMeta,
        senderId.isAcceptableOrUnknown(data['sender_id']!, _senderIdMeta),
      );
    }
    if (data.containsKey('alias')) {
      context.handle(
        _aliasMeta,
        alias.isAcceptableOrUnknown(data['alias']!, _aliasMeta),
      );
    }
    if (data.containsKey('bin6')) {
      context.handle(
        _bin6Meta,
        bin6.isAcceptableOrUnknown(data['bin6']!, _bin6Meta),
      );
    }
    if (data.containsKey('last4')) {
      context.handle(
        _last4Meta,
        last4.isAcceptableOrUnknown(data['last4']!, _last4Meta),
      );
    }
    if (data.containsKey('masked_number')) {
      context.handle(
        _maskedNumberMeta,
        maskedNumber.isAcceptableOrUnknown(
          data['masked_number']!,
          _maskedNumberMeta,
        ),
      );
    }
    if (data.containsKey('color_token')) {
      context.handle(
        _colorTokenMeta,
        colorToken.isAcceptableOrUnknown(data['color_token']!, _colorTokenMeta),
      );
    }
    if (data.containsKey('is_primary')) {
      context.handle(
        _isPrimaryMeta,
        isPrimary.isAcceptableOrUnknown(data['is_primary']!, _isPrimaryMeta),
      );
    }
    if (data.containsKey('is_auto_discovered')) {
      context.handle(
        _isAutoDiscoveredMeta,
        isAutoDiscovered.isAcceptableOrUnknown(
          data['is_auto_discovered']!,
          _isAutoDiscoveredMeta,
        ),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('initial_balance_minor')) {
      context.handle(
        _initialBalanceMinorMeta,
        initialBalanceMinor.isAcceptableOrUnknown(
          data['initial_balance_minor']!,
          _initialBalanceMinorMeta,
        ),
      );
    }
    if (data.containsKey('reported_balance_minor')) {
      context.handle(
        _reportedBalanceMinorMeta,
        reportedBalanceMinor.isAcceptableOrUnknown(
          data['reported_balance_minor']!,
          _reportedBalanceMinorMeta,
        ),
      );
    }
    if (data.containsKey('reported_balance_at')) {
      context.handle(
        _reportedBalanceAtMeta,
        reportedBalanceAt.isAcceptableOrUnknown(
          data['reported_balance_at']!,
          _reportedBalanceAtMeta,
        ),
      );
    }
    if (data.containsKey('last_message_at')) {
      context.handle(
        _lastMessageAtMeta,
        lastMessageAt.isAcceptableOrUnknown(
          data['last_message_at']!,
          _lastMessageAtMeta,
        ),
      );
    }
    if (data.containsKey('archived_at')) {
      context.handle(
        _archivedAtMeta,
        archivedAt.isAcceptableOrUnknown(data['archived_at']!, _archivedAtMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Account map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Account(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      bankId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank_id'],
      ),
      senderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender_id'],
      ),
      alias: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alias'],
      )!,
      bin6: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bin6'],
      ),
      last4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last4'],
      ),
      maskedNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}masked_number'],
      ),
      colorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_token'],
      )!,
      isPrimary: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_primary'],
      )!,
      isAutoDiscovered: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_auto_discovered'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      initialBalanceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}initial_balance_minor'],
      )!,
      reportedBalanceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reported_balance_minor'],
      ),
      reportedBalanceAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reported_balance_at'],
      ),
      lastMessageAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_message_at'],
      ),
      archivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}archived_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }
}

class Account extends DataClass implements Insertable<Account> {
  final String id;
  final String kind;
  final String? bankId;
  final String? senderId;
  final String alias;
  final String? bin6;
  final String? last4;
  final String? maskedNumber;
  final String colorToken;
  final int isPrimary;
  final int isAutoDiscovered;
  final String currency;
  final int initialBalanceMinor;
  final int? reportedBalanceMinor;
  final int? reportedBalanceAt;
  final int? lastMessageAt;
  final int? archivedAt;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final int version;
  const Account({
    required this.id,
    required this.kind,
    this.bankId,
    this.senderId,
    required this.alias,
    this.bin6,
    this.last4,
    this.maskedNumber,
    required this.colorToken,
    required this.isPrimary,
    required this.isAutoDiscovered,
    required this.currency,
    required this.initialBalanceMinor,
    this.reportedBalanceMinor,
    this.reportedBalanceAt,
    this.lastMessageAt,
    this.archivedAt,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.version,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || bankId != null) {
      map['bank_id'] = Variable<String>(bankId);
    }
    if (!nullToAbsent || senderId != null) {
      map['sender_id'] = Variable<String>(senderId);
    }
    map['alias'] = Variable<String>(alias);
    if (!nullToAbsent || bin6 != null) {
      map['bin6'] = Variable<String>(bin6);
    }
    if (!nullToAbsent || last4 != null) {
      map['last4'] = Variable<String>(last4);
    }
    if (!nullToAbsent || maskedNumber != null) {
      map['masked_number'] = Variable<String>(maskedNumber);
    }
    map['color_token'] = Variable<String>(colorToken);
    map['is_primary'] = Variable<int>(isPrimary);
    map['is_auto_discovered'] = Variable<int>(isAutoDiscovered);
    map['currency'] = Variable<String>(currency);
    map['initial_balance_minor'] = Variable<int>(initialBalanceMinor);
    if (!nullToAbsent || reportedBalanceMinor != null) {
      map['reported_balance_minor'] = Variable<int>(reportedBalanceMinor);
    }
    if (!nullToAbsent || reportedBalanceAt != null) {
      map['reported_balance_at'] = Variable<int>(reportedBalanceAt);
    }
    if (!nullToAbsent || lastMessageAt != null) {
      map['last_message_at'] = Variable<int>(lastMessageAt);
    }
    if (!nullToAbsent || archivedAt != null) {
      map['archived_at'] = Variable<int>(archivedAt);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['version'] = Variable<int>(version);
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      kind: Value(kind),
      bankId: bankId == null && nullToAbsent
          ? const Value.absent()
          : Value(bankId),
      senderId: senderId == null && nullToAbsent
          ? const Value.absent()
          : Value(senderId),
      alias: Value(alias),
      bin6: bin6 == null && nullToAbsent ? const Value.absent() : Value(bin6),
      last4: last4 == null && nullToAbsent
          ? const Value.absent()
          : Value(last4),
      maskedNumber: maskedNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(maskedNumber),
      colorToken: Value(colorToken),
      isPrimary: Value(isPrimary),
      isAutoDiscovered: Value(isAutoDiscovered),
      currency: Value(currency),
      initialBalanceMinor: Value(initialBalanceMinor),
      reportedBalanceMinor: reportedBalanceMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(reportedBalanceMinor),
      reportedBalanceAt: reportedBalanceAt == null && nullToAbsent
          ? const Value.absent()
          : Value(reportedBalanceAt),
      lastMessageAt: lastMessageAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastMessageAt),
      archivedAt: archivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      version: Value(version),
    );
  }

  factory Account.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Account(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      bankId: serializer.fromJson<String?>(json['bankId']),
      senderId: serializer.fromJson<String?>(json['senderId']),
      alias: serializer.fromJson<String>(json['alias']),
      bin6: serializer.fromJson<String?>(json['bin6']),
      last4: serializer.fromJson<String?>(json['last4']),
      maskedNumber: serializer.fromJson<String?>(json['maskedNumber']),
      colorToken: serializer.fromJson<String>(json['colorToken']),
      isPrimary: serializer.fromJson<int>(json['isPrimary']),
      isAutoDiscovered: serializer.fromJson<int>(json['isAutoDiscovered']),
      currency: serializer.fromJson<String>(json['currency']),
      initialBalanceMinor: serializer.fromJson<int>(
        json['initialBalanceMinor'],
      ),
      reportedBalanceMinor: serializer.fromJson<int?>(
        json['reportedBalanceMinor'],
      ),
      reportedBalanceAt: serializer.fromJson<int?>(json['reportedBalanceAt']),
      lastMessageAt: serializer.fromJson<int?>(json['lastMessageAt']),
      archivedAt: serializer.fromJson<int?>(json['archivedAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      version: serializer.fromJson<int>(json['version']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<String>(kind),
      'bankId': serializer.toJson<String?>(bankId),
      'senderId': serializer.toJson<String?>(senderId),
      'alias': serializer.toJson<String>(alias),
      'bin6': serializer.toJson<String?>(bin6),
      'last4': serializer.toJson<String?>(last4),
      'maskedNumber': serializer.toJson<String?>(maskedNumber),
      'colorToken': serializer.toJson<String>(colorToken),
      'isPrimary': serializer.toJson<int>(isPrimary),
      'isAutoDiscovered': serializer.toJson<int>(isAutoDiscovered),
      'currency': serializer.toJson<String>(currency),
      'initialBalanceMinor': serializer.toJson<int>(initialBalanceMinor),
      'reportedBalanceMinor': serializer.toJson<int?>(reportedBalanceMinor),
      'reportedBalanceAt': serializer.toJson<int?>(reportedBalanceAt),
      'lastMessageAt': serializer.toJson<int?>(lastMessageAt),
      'archivedAt': serializer.toJson<int?>(archivedAt),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'version': serializer.toJson<int>(version),
    };
  }

  Account copyWith({
    String? id,
    String? kind,
    Value<String?> bankId = const Value.absent(),
    Value<String?> senderId = const Value.absent(),
    String? alias,
    Value<String?> bin6 = const Value.absent(),
    Value<String?> last4 = const Value.absent(),
    Value<String?> maskedNumber = const Value.absent(),
    String? colorToken,
    int? isPrimary,
    int? isAutoDiscovered,
    String? currency,
    int? initialBalanceMinor,
    Value<int?> reportedBalanceMinor = const Value.absent(),
    Value<int?> reportedBalanceAt = const Value.absent(),
    Value<int?> lastMessageAt = const Value.absent(),
    Value<int?> archivedAt = const Value.absent(),
    int? createdAt,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    int? version,
  }) => Account(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    bankId: bankId.present ? bankId.value : this.bankId,
    senderId: senderId.present ? senderId.value : this.senderId,
    alias: alias ?? this.alias,
    bin6: bin6.present ? bin6.value : this.bin6,
    last4: last4.present ? last4.value : this.last4,
    maskedNumber: maskedNumber.present ? maskedNumber.value : this.maskedNumber,
    colorToken: colorToken ?? this.colorToken,
    isPrimary: isPrimary ?? this.isPrimary,
    isAutoDiscovered: isAutoDiscovered ?? this.isAutoDiscovered,
    currency: currency ?? this.currency,
    initialBalanceMinor: initialBalanceMinor ?? this.initialBalanceMinor,
    reportedBalanceMinor: reportedBalanceMinor.present
        ? reportedBalanceMinor.value
        : this.reportedBalanceMinor,
    reportedBalanceAt: reportedBalanceAt.present
        ? reportedBalanceAt.value
        : this.reportedBalanceAt,
    lastMessageAt: lastMessageAt.present
        ? lastMessageAt.value
        : this.lastMessageAt,
    archivedAt: archivedAt.present ? archivedAt.value : this.archivedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    version: version ?? this.version,
  );
  Account copyWithCompanion(AccountsCompanion data) {
    return Account(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      bankId: data.bankId.present ? data.bankId.value : this.bankId,
      senderId: data.senderId.present ? data.senderId.value : this.senderId,
      alias: data.alias.present ? data.alias.value : this.alias,
      bin6: data.bin6.present ? data.bin6.value : this.bin6,
      last4: data.last4.present ? data.last4.value : this.last4,
      maskedNumber: data.maskedNumber.present
          ? data.maskedNumber.value
          : this.maskedNumber,
      colorToken: data.colorToken.present
          ? data.colorToken.value
          : this.colorToken,
      isPrimary: data.isPrimary.present ? data.isPrimary.value : this.isPrimary,
      isAutoDiscovered: data.isAutoDiscovered.present
          ? data.isAutoDiscovered.value
          : this.isAutoDiscovered,
      currency: data.currency.present ? data.currency.value : this.currency,
      initialBalanceMinor: data.initialBalanceMinor.present
          ? data.initialBalanceMinor.value
          : this.initialBalanceMinor,
      reportedBalanceMinor: data.reportedBalanceMinor.present
          ? data.reportedBalanceMinor.value
          : this.reportedBalanceMinor,
      reportedBalanceAt: data.reportedBalanceAt.present
          ? data.reportedBalanceAt.value
          : this.reportedBalanceAt,
      lastMessageAt: data.lastMessageAt.present
          ? data.lastMessageAt.value
          : this.lastMessageAt,
      archivedAt: data.archivedAt.present
          ? data.archivedAt.value
          : this.archivedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      version: data.version.present ? data.version.value : this.version,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Account(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('bankId: $bankId, ')
          ..write('senderId: $senderId, ')
          ..write('alias: $alias, ')
          ..write('bin6: $bin6, ')
          ..write('last4: $last4, ')
          ..write('maskedNumber: $maskedNumber, ')
          ..write('colorToken: $colorToken, ')
          ..write('isPrimary: $isPrimary, ')
          ..write('isAutoDiscovered: $isAutoDiscovered, ')
          ..write('currency: $currency, ')
          ..write('initialBalanceMinor: $initialBalanceMinor, ')
          ..write('reportedBalanceMinor: $reportedBalanceMinor, ')
          ..write('reportedBalanceAt: $reportedBalanceAt, ')
          ..write('lastMessageAt: $lastMessageAt, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('version: $version')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    kind,
    bankId,
    senderId,
    alias,
    bin6,
    last4,
    maskedNumber,
    colorToken,
    isPrimary,
    isAutoDiscovered,
    currency,
    initialBalanceMinor,
    reportedBalanceMinor,
    reportedBalanceAt,
    lastMessageAt,
    archivedAt,
    createdAt,
    updatedAt,
    deletedAt,
    version,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Account &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.bankId == this.bankId &&
          other.senderId == this.senderId &&
          other.alias == this.alias &&
          other.bin6 == this.bin6 &&
          other.last4 == this.last4 &&
          other.maskedNumber == this.maskedNumber &&
          other.colorToken == this.colorToken &&
          other.isPrimary == this.isPrimary &&
          other.isAutoDiscovered == this.isAutoDiscovered &&
          other.currency == this.currency &&
          other.initialBalanceMinor == this.initialBalanceMinor &&
          other.reportedBalanceMinor == this.reportedBalanceMinor &&
          other.reportedBalanceAt == this.reportedBalanceAt &&
          other.lastMessageAt == this.lastMessageAt &&
          other.archivedAt == this.archivedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.version == this.version);
}

class AccountsCompanion extends UpdateCompanion<Account> {
  final Value<String> id;
  final Value<String> kind;
  final Value<String?> bankId;
  final Value<String?> senderId;
  final Value<String> alias;
  final Value<String?> bin6;
  final Value<String?> last4;
  final Value<String?> maskedNumber;
  final Value<String> colorToken;
  final Value<int> isPrimary;
  final Value<int> isAutoDiscovered;
  final Value<String> currency;
  final Value<int> initialBalanceMinor;
  final Value<int?> reportedBalanceMinor;
  final Value<int?> reportedBalanceAt;
  final Value<int?> lastMessageAt;
  final Value<int?> archivedAt;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> version;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.bankId = const Value.absent(),
    this.senderId = const Value.absent(),
    this.alias = const Value.absent(),
    this.bin6 = const Value.absent(),
    this.last4 = const Value.absent(),
    this.maskedNumber = const Value.absent(),
    this.colorToken = const Value.absent(),
    this.isPrimary = const Value.absent(),
    this.isAutoDiscovered = const Value.absent(),
    this.currency = const Value.absent(),
    this.initialBalanceMinor = const Value.absent(),
    this.reportedBalanceMinor = const Value.absent(),
    this.reportedBalanceAt = const Value.absent(),
    this.lastMessageAt = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String kind,
    this.bankId = const Value.absent(),
    this.senderId = const Value.absent(),
    this.alias = const Value.absent(),
    this.bin6 = const Value.absent(),
    this.last4 = const Value.absent(),
    this.maskedNumber = const Value.absent(),
    this.colorToken = const Value.absent(),
    this.isPrimary = const Value.absent(),
    this.isAutoDiscovered = const Value.absent(),
    this.currency = const Value.absent(),
    this.initialBalanceMinor = const Value.absent(),
    this.reportedBalanceMinor = const Value.absent(),
    this.reportedBalanceAt = const Value.absent(),
    this.lastMessageAt = const Value.absent(),
    this.archivedAt = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       kind = Value(kind),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Account> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<String>? bankId,
    Expression<String>? senderId,
    Expression<String>? alias,
    Expression<String>? bin6,
    Expression<String>? last4,
    Expression<String>? maskedNumber,
    Expression<String>? colorToken,
    Expression<int>? isPrimary,
    Expression<int>? isAutoDiscovered,
    Expression<String>? currency,
    Expression<int>? initialBalanceMinor,
    Expression<int>? reportedBalanceMinor,
    Expression<int>? reportedBalanceAt,
    Expression<int>? lastMessageAt,
    Expression<int>? archivedAt,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? version,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (bankId != null) 'bank_id': bankId,
      if (senderId != null) 'sender_id': senderId,
      if (alias != null) 'alias': alias,
      if (bin6 != null) 'bin6': bin6,
      if (last4 != null) 'last4': last4,
      if (maskedNumber != null) 'masked_number': maskedNumber,
      if (colorToken != null) 'color_token': colorToken,
      if (isPrimary != null) 'is_primary': isPrimary,
      if (isAutoDiscovered != null) 'is_auto_discovered': isAutoDiscovered,
      if (currency != null) 'currency': currency,
      if (initialBalanceMinor != null)
        'initial_balance_minor': initialBalanceMinor,
      if (reportedBalanceMinor != null)
        'reported_balance_minor': reportedBalanceMinor,
      if (reportedBalanceAt != null) 'reported_balance_at': reportedBalanceAt,
      if (lastMessageAt != null) 'last_message_at': lastMessageAt,
      if (archivedAt != null) 'archived_at': archivedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (version != null) 'version': version,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? kind,
    Value<String?>? bankId,
    Value<String?>? senderId,
    Value<String>? alias,
    Value<String?>? bin6,
    Value<String?>? last4,
    Value<String?>? maskedNumber,
    Value<String>? colorToken,
    Value<int>? isPrimary,
    Value<int>? isAutoDiscovered,
    Value<String>? currency,
    Value<int>? initialBalanceMinor,
    Value<int?>? reportedBalanceMinor,
    Value<int?>? reportedBalanceAt,
    Value<int?>? lastMessageAt,
    Value<int?>? archivedAt,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? version,
    Value<int>? rowid,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      bankId: bankId ?? this.bankId,
      senderId: senderId ?? this.senderId,
      alias: alias ?? this.alias,
      bin6: bin6 ?? this.bin6,
      last4: last4 ?? this.last4,
      maskedNumber: maskedNumber ?? this.maskedNumber,
      colorToken: colorToken ?? this.colorToken,
      isPrimary: isPrimary ?? this.isPrimary,
      isAutoDiscovered: isAutoDiscovered ?? this.isAutoDiscovered,
      currency: currency ?? this.currency,
      initialBalanceMinor: initialBalanceMinor ?? this.initialBalanceMinor,
      reportedBalanceMinor: reportedBalanceMinor ?? this.reportedBalanceMinor,
      reportedBalanceAt: reportedBalanceAt ?? this.reportedBalanceAt,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      archivedAt: archivedAt ?? this.archivedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      version: version ?? this.version,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (bankId.present) {
      map['bank_id'] = Variable<String>(bankId.value);
    }
    if (senderId.present) {
      map['sender_id'] = Variable<String>(senderId.value);
    }
    if (alias.present) {
      map['alias'] = Variable<String>(alias.value);
    }
    if (bin6.present) {
      map['bin6'] = Variable<String>(bin6.value);
    }
    if (last4.present) {
      map['last4'] = Variable<String>(last4.value);
    }
    if (maskedNumber.present) {
      map['masked_number'] = Variable<String>(maskedNumber.value);
    }
    if (colorToken.present) {
      map['color_token'] = Variable<String>(colorToken.value);
    }
    if (isPrimary.present) {
      map['is_primary'] = Variable<int>(isPrimary.value);
    }
    if (isAutoDiscovered.present) {
      map['is_auto_discovered'] = Variable<int>(isAutoDiscovered.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (initialBalanceMinor.present) {
      map['initial_balance_minor'] = Variable<int>(initialBalanceMinor.value);
    }
    if (reportedBalanceMinor.present) {
      map['reported_balance_minor'] = Variable<int>(reportedBalanceMinor.value);
    }
    if (reportedBalanceAt.present) {
      map['reported_balance_at'] = Variable<int>(reportedBalanceAt.value);
    }
    if (lastMessageAt.present) {
      map['last_message_at'] = Variable<int>(lastMessageAt.value);
    }
    if (archivedAt.present) {
      map['archived_at'] = Variable<int>(archivedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('bankId: $bankId, ')
          ..write('senderId: $senderId, ')
          ..write('alias: $alias, ')
          ..write('bin6: $bin6, ')
          ..write('last4: $last4, ')
          ..write('maskedNumber: $maskedNumber, ')
          ..write('colorToken: $colorToken, ')
          ..write('isPrimary: $isPrimary, ')
          ..write('isAutoDiscovered: $isAutoDiscovered, ')
          ..write('currency: $currency, ')
          ..write('initialBalanceMinor: $initialBalanceMinor, ')
          ..write('reportedBalanceMinor: $reportedBalanceMinor, ')
          ..write('reportedBalanceAt: $reportedBalanceAt, ')
          ..write('lastMessageAt: $lastMessageAt, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('version: $version, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TaxonomyVersionsTable extends TaxonomyVersions
    with TableInfo<$TaxonomyVersionsTable, TaxonomyVersion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TaxonomyVersionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _publishedAtMeta = const VerificationMeta(
    'publishedAt',
  );
  @override
  late final GeneratedColumn<int> publishedAt = GeneratedColumn<int>(
    'published_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMappingJsonMeta = const VerificationMeta(
    'idMappingJson',
  );
  @override
  late final GeneratedColumn<String> idMappingJson = GeneratedColumn<String>(
    'id_mapping_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [version, publishedAt, idMappingJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'taxonomy_versions';
  @override
  VerificationContext validateIntegrity(
    Insertable<TaxonomyVersion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('published_at')) {
      context.handle(
        _publishedAtMeta,
        publishedAt.isAcceptableOrUnknown(
          data['published_at']!,
          _publishedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_publishedAtMeta);
    }
    if (data.containsKey('id_mapping_json')) {
      context.handle(
        _idMappingJsonMeta,
        idMappingJson.isAcceptableOrUnknown(
          data['id_mapping_json']!,
          _idMappingJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idMappingJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {version};
  @override
  TaxonomyVersion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaxonomyVersion(
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      publishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}published_at'],
      )!,
      idMappingJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_mapping_json'],
      )!,
    );
  }

  @override
  $TaxonomyVersionsTable createAlias(String alias) {
    return $TaxonomyVersionsTable(attachedDatabase, alias);
  }
}

class TaxonomyVersion extends DataClass implements Insertable<TaxonomyVersion> {
  final int version;
  final int publishedAt;
  final String idMappingJson;
  const TaxonomyVersion({
    required this.version,
    required this.publishedAt,
    required this.idMappingJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['published_at'] = Variable<int>(publishedAt);
    map['id_mapping_json'] = Variable<String>(idMappingJson);
    return map;
  }

  TaxonomyVersionsCompanion toCompanion(bool nullToAbsent) {
    return TaxonomyVersionsCompanion(
      version: Value(version),
      publishedAt: Value(publishedAt),
      idMappingJson: Value(idMappingJson),
    );
  }

  factory TaxonomyVersion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaxonomyVersion(
      version: serializer.fromJson<int>(json['version']),
      publishedAt: serializer.fromJson<int>(json['publishedAt']),
      idMappingJson: serializer.fromJson<String>(json['idMappingJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'publishedAt': serializer.toJson<int>(publishedAt),
      'idMappingJson': serializer.toJson<String>(idMappingJson),
    };
  }

  TaxonomyVersion copyWith({
    int? version,
    int? publishedAt,
    String? idMappingJson,
  }) => TaxonomyVersion(
    version: version ?? this.version,
    publishedAt: publishedAt ?? this.publishedAt,
    idMappingJson: idMappingJson ?? this.idMappingJson,
  );
  TaxonomyVersion copyWithCompanion(TaxonomyVersionsCompanion data) {
    return TaxonomyVersion(
      version: data.version.present ? data.version.value : this.version,
      publishedAt: data.publishedAt.present
          ? data.publishedAt.value
          : this.publishedAt,
      idMappingJson: data.idMappingJson.present
          ? data.idMappingJson.value
          : this.idMappingJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaxonomyVersion(')
          ..write('version: $version, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('idMappingJson: $idMappingJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(version, publishedAt, idMappingJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaxonomyVersion &&
          other.version == this.version &&
          other.publishedAt == this.publishedAt &&
          other.idMappingJson == this.idMappingJson);
}

class TaxonomyVersionsCompanion extends UpdateCompanion<TaxonomyVersion> {
  final Value<int> version;
  final Value<int> publishedAt;
  final Value<String> idMappingJson;
  const TaxonomyVersionsCompanion({
    this.version = const Value.absent(),
    this.publishedAt = const Value.absent(),
    this.idMappingJson = const Value.absent(),
  });
  TaxonomyVersionsCompanion.insert({
    this.version = const Value.absent(),
    required int publishedAt,
    required String idMappingJson,
  }) : publishedAt = Value(publishedAt),
       idMappingJson = Value(idMappingJson);
  static Insertable<TaxonomyVersion> custom({
    Expression<int>? version,
    Expression<int>? publishedAt,
    Expression<String>? idMappingJson,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (publishedAt != null) 'published_at': publishedAt,
      if (idMappingJson != null) 'id_mapping_json': idMappingJson,
    });
  }

  TaxonomyVersionsCompanion copyWith({
    Value<int>? version,
    Value<int>? publishedAt,
    Value<String>? idMappingJson,
  }) {
    return TaxonomyVersionsCompanion(
      version: version ?? this.version,
      publishedAt: publishedAt ?? this.publishedAt,
      idMappingJson: idMappingJson ?? this.idMappingJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (publishedAt.present) {
      map['published_at'] = Variable<int>(publishedAt.value);
    }
    if (idMappingJson.present) {
      map['id_mapping_json'] = Variable<String>(idMappingJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TaxonomyVersionsCompanion(')
          ..write('version: $version, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('idMappingJson: $idMappingJson')
          ..write(')'))
        .toString();
  }
}

class $TaxonomyCategoriesTable extends TaxonomyCategories
    with TableInfo<$TaxonomyCategoriesTable, TaxonomyCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TaxonomyCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES taxonomy_categories (id)',
    ),
  );
  static const VerificationMeta _taxonomyVersionMeta = const VerificationMeta(
    'taxonomyVersion',
  );
  @override
  late final GeneratedColumn<int> taxonomyVersion = GeneratedColumn<int>(
    'taxonomy_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES taxonomy_versions (version)',
    ),
  );
  static const VerificationMeta _labelFaMeta = const VerificationMeta(
    'labelFa',
  );
  @override
  late final GeneratedColumn<String> labelFa = GeneratedColumn<String>(
    'label_fa',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelEnMeta = const VerificationMeta(
    'labelEn',
  );
  @override
  late final GeneratedColumn<String> labelEn = GeneratedColumn<String>(
    'label_en',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionFaMeta = const VerificationMeta(
    'descriptionFa',
  );
  @override
  late final GeneratedColumn<String> descriptionFa = GeneratedColumn<String>(
    'description_fa',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorTokenMeta = const VerificationMeta(
    'colorToken',
  );
  @override
  late final GeneratedColumn<String> colorToken = GeneratedColumn<String>(
    'color_token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<int> isActive = GeneratedColumn<int>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    parentId,
    taxonomyVersion,
    labelFa,
    labelEn,
    descriptionFa,
    icon,
    colorToken,
    kind,
    sortOrder,
    isActive,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'taxonomy_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<TaxonomyCategory> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('taxonomy_version')) {
      context.handle(
        _taxonomyVersionMeta,
        taxonomyVersion.isAcceptableOrUnknown(
          data['taxonomy_version']!,
          _taxonomyVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_taxonomyVersionMeta);
    }
    if (data.containsKey('label_fa')) {
      context.handle(
        _labelFaMeta,
        labelFa.isAcceptableOrUnknown(data['label_fa']!, _labelFaMeta),
      );
    } else if (isInserting) {
      context.missing(_labelFaMeta);
    }
    if (data.containsKey('label_en')) {
      context.handle(
        _labelEnMeta,
        labelEn.isAcceptableOrUnknown(data['label_en']!, _labelEnMeta),
      );
    } else if (isInserting) {
      context.missing(_labelEnMeta);
    }
    if (data.containsKey('description_fa')) {
      context.handle(
        _descriptionFaMeta,
        descriptionFa.isAcceptableOrUnknown(
          data['description_fa']!,
          _descriptionFaMeta,
        ),
      );
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('color_token')) {
      context.handle(
        _colorTokenMeta,
        colorToken.isAcceptableOrUnknown(data['color_token']!, _colorTokenMeta),
      );
    } else if (isInserting) {
      context.missing(_colorTokenMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    } else if (isInserting) {
      context.missing(_isActiveMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TaxonomyCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaxonomyCategory(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      taxonomyVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}taxonomy_version'],
      )!,
      labelFa: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label_fa'],
      )!,
      labelEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label_en'],
      )!,
      descriptionFa: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description_fa'],
      ),
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      )!,
      colorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_token'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $TaxonomyCategoriesTable createAlias(String alias) {
    return $TaxonomyCategoriesTable(attachedDatabase, alias);
  }
}

class TaxonomyCategory extends DataClass
    implements Insertable<TaxonomyCategory> {
  final String id;
  final String? parentId;
  final int taxonomyVersion;
  final String labelFa;
  final String labelEn;
  final String? descriptionFa;
  final String icon;
  final String colorToken;
  final String kind;
  final int sortOrder;
  final int isActive;
  const TaxonomyCategory({
    required this.id,
    this.parentId,
    required this.taxonomyVersion,
    required this.labelFa,
    required this.labelEn,
    this.descriptionFa,
    required this.icon,
    required this.colorToken,
    required this.kind,
    required this.sortOrder,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['taxonomy_version'] = Variable<int>(taxonomyVersion);
    map['label_fa'] = Variable<String>(labelFa);
    map['label_en'] = Variable<String>(labelEn);
    if (!nullToAbsent || descriptionFa != null) {
      map['description_fa'] = Variable<String>(descriptionFa);
    }
    map['icon'] = Variable<String>(icon);
    map['color_token'] = Variable<String>(colorToken);
    map['kind'] = Variable<String>(kind);
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_active'] = Variable<int>(isActive);
    return map;
  }

  TaxonomyCategoriesCompanion toCompanion(bool nullToAbsent) {
    return TaxonomyCategoriesCompanion(
      id: Value(id),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      taxonomyVersion: Value(taxonomyVersion),
      labelFa: Value(labelFa),
      labelEn: Value(labelEn),
      descriptionFa: descriptionFa == null && nullToAbsent
          ? const Value.absent()
          : Value(descriptionFa),
      icon: Value(icon),
      colorToken: Value(colorToken),
      kind: Value(kind),
      sortOrder: Value(sortOrder),
      isActive: Value(isActive),
    );
  }

  factory TaxonomyCategory.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaxonomyCategory(
      id: serializer.fromJson<String>(json['id']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      taxonomyVersion: serializer.fromJson<int>(json['taxonomyVersion']),
      labelFa: serializer.fromJson<String>(json['labelFa']),
      labelEn: serializer.fromJson<String>(json['labelEn']),
      descriptionFa: serializer.fromJson<String?>(json['descriptionFa']),
      icon: serializer.fromJson<String>(json['icon']),
      colorToken: serializer.fromJson<String>(json['colorToken']),
      kind: serializer.fromJson<String>(json['kind']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isActive: serializer.fromJson<int>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'parentId': serializer.toJson<String?>(parentId),
      'taxonomyVersion': serializer.toJson<int>(taxonomyVersion),
      'labelFa': serializer.toJson<String>(labelFa),
      'labelEn': serializer.toJson<String>(labelEn),
      'descriptionFa': serializer.toJson<String?>(descriptionFa),
      'icon': serializer.toJson<String>(icon),
      'colorToken': serializer.toJson<String>(colorToken),
      'kind': serializer.toJson<String>(kind),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isActive': serializer.toJson<int>(isActive),
    };
  }

  TaxonomyCategory copyWith({
    String? id,
    Value<String?> parentId = const Value.absent(),
    int? taxonomyVersion,
    String? labelFa,
    String? labelEn,
    Value<String?> descriptionFa = const Value.absent(),
    String? icon,
    String? colorToken,
    String? kind,
    int? sortOrder,
    int? isActive,
  }) => TaxonomyCategory(
    id: id ?? this.id,
    parentId: parentId.present ? parentId.value : this.parentId,
    taxonomyVersion: taxonomyVersion ?? this.taxonomyVersion,
    labelFa: labelFa ?? this.labelFa,
    labelEn: labelEn ?? this.labelEn,
    descriptionFa: descriptionFa.present
        ? descriptionFa.value
        : this.descriptionFa,
    icon: icon ?? this.icon,
    colorToken: colorToken ?? this.colorToken,
    kind: kind ?? this.kind,
    sortOrder: sortOrder ?? this.sortOrder,
    isActive: isActive ?? this.isActive,
  );
  TaxonomyCategory copyWithCompanion(TaxonomyCategoriesCompanion data) {
    return TaxonomyCategory(
      id: data.id.present ? data.id.value : this.id,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      taxonomyVersion: data.taxonomyVersion.present
          ? data.taxonomyVersion.value
          : this.taxonomyVersion,
      labelFa: data.labelFa.present ? data.labelFa.value : this.labelFa,
      labelEn: data.labelEn.present ? data.labelEn.value : this.labelEn,
      descriptionFa: data.descriptionFa.present
          ? data.descriptionFa.value
          : this.descriptionFa,
      icon: data.icon.present ? data.icon.value : this.icon,
      colorToken: data.colorToken.present
          ? data.colorToken.value
          : this.colorToken,
      kind: data.kind.present ? data.kind.value : this.kind,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaxonomyCategory(')
          ..write('id: $id, ')
          ..write('parentId: $parentId, ')
          ..write('taxonomyVersion: $taxonomyVersion, ')
          ..write('labelFa: $labelFa, ')
          ..write('labelEn: $labelEn, ')
          ..write('descriptionFa: $descriptionFa, ')
          ..write('icon: $icon, ')
          ..write('colorToken: $colorToken, ')
          ..write('kind: $kind, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    parentId,
    taxonomyVersion,
    labelFa,
    labelEn,
    descriptionFa,
    icon,
    colorToken,
    kind,
    sortOrder,
    isActive,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaxonomyCategory &&
          other.id == this.id &&
          other.parentId == this.parentId &&
          other.taxonomyVersion == this.taxonomyVersion &&
          other.labelFa == this.labelFa &&
          other.labelEn == this.labelEn &&
          other.descriptionFa == this.descriptionFa &&
          other.icon == this.icon &&
          other.colorToken == this.colorToken &&
          other.kind == this.kind &&
          other.sortOrder == this.sortOrder &&
          other.isActive == this.isActive);
}

class TaxonomyCategoriesCompanion extends UpdateCompanion<TaxonomyCategory> {
  final Value<String> id;
  final Value<String?> parentId;
  final Value<int> taxonomyVersion;
  final Value<String> labelFa;
  final Value<String> labelEn;
  final Value<String?> descriptionFa;
  final Value<String> icon;
  final Value<String> colorToken;
  final Value<String> kind;
  final Value<int> sortOrder;
  final Value<int> isActive;
  final Value<int> rowid;
  const TaxonomyCategoriesCompanion({
    this.id = const Value.absent(),
    this.parentId = const Value.absent(),
    this.taxonomyVersion = const Value.absent(),
    this.labelFa = const Value.absent(),
    this.labelEn = const Value.absent(),
    this.descriptionFa = const Value.absent(),
    this.icon = const Value.absent(),
    this.colorToken = const Value.absent(),
    this.kind = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TaxonomyCategoriesCompanion.insert({
    required String id,
    this.parentId = const Value.absent(),
    required int taxonomyVersion,
    required String labelFa,
    required String labelEn,
    this.descriptionFa = const Value.absent(),
    required String icon,
    required String colorToken,
    required String kind,
    required int sortOrder,
    required int isActive,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       taxonomyVersion = Value(taxonomyVersion),
       labelFa = Value(labelFa),
       labelEn = Value(labelEn),
       icon = Value(icon),
       colorToken = Value(colorToken),
       kind = Value(kind),
       sortOrder = Value(sortOrder),
       isActive = Value(isActive);
  static Insertable<TaxonomyCategory> custom({
    Expression<String>? id,
    Expression<String>? parentId,
    Expression<int>? taxonomyVersion,
    Expression<String>? labelFa,
    Expression<String>? labelEn,
    Expression<String>? descriptionFa,
    Expression<String>? icon,
    Expression<String>? colorToken,
    Expression<String>? kind,
    Expression<int>? sortOrder,
    Expression<int>? isActive,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (parentId != null) 'parent_id': parentId,
      if (taxonomyVersion != null) 'taxonomy_version': taxonomyVersion,
      if (labelFa != null) 'label_fa': labelFa,
      if (labelEn != null) 'label_en': labelEn,
      if (descriptionFa != null) 'description_fa': descriptionFa,
      if (icon != null) 'icon': icon,
      if (colorToken != null) 'color_token': colorToken,
      if (kind != null) 'kind': kind,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isActive != null) 'is_active': isActive,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TaxonomyCategoriesCompanion copyWith({
    Value<String>? id,
    Value<String?>? parentId,
    Value<int>? taxonomyVersion,
    Value<String>? labelFa,
    Value<String>? labelEn,
    Value<String?>? descriptionFa,
    Value<String>? icon,
    Value<String>? colorToken,
    Value<String>? kind,
    Value<int>? sortOrder,
    Value<int>? isActive,
    Value<int>? rowid,
  }) {
    return TaxonomyCategoriesCompanion(
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      taxonomyVersion: taxonomyVersion ?? this.taxonomyVersion,
      labelFa: labelFa ?? this.labelFa,
      labelEn: labelEn ?? this.labelEn,
      descriptionFa: descriptionFa ?? this.descriptionFa,
      icon: icon ?? this.icon,
      colorToken: colorToken ?? this.colorToken,
      kind: kind ?? this.kind,
      sortOrder: sortOrder ?? this.sortOrder,
      isActive: isActive ?? this.isActive,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (taxonomyVersion.present) {
      map['taxonomy_version'] = Variable<int>(taxonomyVersion.value);
    }
    if (labelFa.present) {
      map['label_fa'] = Variable<String>(labelFa.value);
    }
    if (labelEn.present) {
      map['label_en'] = Variable<String>(labelEn.value);
    }
    if (descriptionFa.present) {
      map['description_fa'] = Variable<String>(descriptionFa.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colorToken.present) {
      map['color_token'] = Variable<String>(colorToken.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<int>(isActive.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TaxonomyCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('parentId: $parentId, ')
          ..write('taxonomyVersion: $taxonomyVersion, ')
          ..write('labelFa: $labelFa, ')
          ..write('labelEn: $labelEn, ')
          ..write('descriptionFa: $descriptionFa, ')
          ..write('icon: $icon, ')
          ..write('colorToken: $colorToken, ')
          ..write('kind: $kind, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isActive: $isActive, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserCategoriesTable extends UserCategories
    with TableInfo<$UserCategoriesTable, UserCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentCategoryIdMeta = const VerificationMeta(
    'parentCategoryId',
  );
  @override
  late final GeneratedColumn<String> parentCategoryId = GeneratedColumn<String>(
    'parent_category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES taxonomy_categories (id)',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorTokenMeta = const VerificationMeta(
    'colorToken',
  );
  @override
  late final GeneratedColumn<String> colorToken = GeneratedColumn<String>(
    'color_token',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    parentCategoryId,
    name,
    icon,
    colorToken,
    createdAt,
    updatedAt,
    deletedAt,
    version,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserCategory> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('parent_category_id')) {
      context.handle(
        _parentCategoryIdMeta,
        parentCategoryId.isAcceptableOrUnknown(
          data['parent_category_id']!,
          _parentCategoryIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_parentCategoryIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('color_token')) {
      context.handle(
        _colorTokenMeta,
        colorToken.isAcceptableOrUnknown(data['color_token']!, _colorTokenMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserCategory(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      parentCategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_category_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      colorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_token'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
    );
  }

  @override
  $UserCategoriesTable createAlias(String alias) {
    return $UserCategoriesTable(attachedDatabase, alias);
  }
}

class UserCategory extends DataClass implements Insertable<UserCategory> {
  final String id;
  final String parentCategoryId;
  final String name;
  final String? icon;
  final String? colorToken;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final int version;
  const UserCategory({
    required this.id,
    required this.parentCategoryId,
    required this.name,
    this.icon,
    this.colorToken,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.version,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['parent_category_id'] = Variable<String>(parentCategoryId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || colorToken != null) {
      map['color_token'] = Variable<String>(colorToken);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['version'] = Variable<int>(version);
    return map;
  }

  UserCategoriesCompanion toCompanion(bool nullToAbsent) {
    return UserCategoriesCompanion(
      id: Value(id),
      parentCategoryId: Value(parentCategoryId),
      name: Value(name),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      colorToken: colorToken == null && nullToAbsent
          ? const Value.absent()
          : Value(colorToken),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      version: Value(version),
    );
  }

  factory UserCategory.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserCategory(
      id: serializer.fromJson<String>(json['id']),
      parentCategoryId: serializer.fromJson<String>(json['parentCategoryId']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String?>(json['icon']),
      colorToken: serializer.fromJson<String?>(json['colorToken']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      version: serializer.fromJson<int>(json['version']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'parentCategoryId': serializer.toJson<String>(parentCategoryId),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String?>(icon),
      'colorToken': serializer.toJson<String?>(colorToken),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'version': serializer.toJson<int>(version),
    };
  }

  UserCategory copyWith({
    String? id,
    String? parentCategoryId,
    String? name,
    Value<String?> icon = const Value.absent(),
    Value<String?> colorToken = const Value.absent(),
    int? createdAt,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    int? version,
  }) => UserCategory(
    id: id ?? this.id,
    parentCategoryId: parentCategoryId ?? this.parentCategoryId,
    name: name ?? this.name,
    icon: icon.present ? icon.value : this.icon,
    colorToken: colorToken.present ? colorToken.value : this.colorToken,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    version: version ?? this.version,
  );
  UserCategory copyWithCompanion(UserCategoriesCompanion data) {
    return UserCategory(
      id: data.id.present ? data.id.value : this.id,
      parentCategoryId: data.parentCategoryId.present
          ? data.parentCategoryId.value
          : this.parentCategoryId,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      colorToken: data.colorToken.present
          ? data.colorToken.value
          : this.colorToken,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      version: data.version.present ? data.version.value : this.version,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserCategory(')
          ..write('id: $id, ')
          ..write('parentCategoryId: $parentCategoryId, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorToken: $colorToken, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('version: $version')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    parentCategoryId,
    name,
    icon,
    colorToken,
    createdAt,
    updatedAt,
    deletedAt,
    version,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserCategory &&
          other.id == this.id &&
          other.parentCategoryId == this.parentCategoryId &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.colorToken == this.colorToken &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.version == this.version);
}

class UserCategoriesCompanion extends UpdateCompanion<UserCategory> {
  final Value<String> id;
  final Value<String> parentCategoryId;
  final Value<String> name;
  final Value<String?> icon;
  final Value<String?> colorToken;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> version;
  final Value<int> rowid;
  const UserCategoriesCompanion({
    this.id = const Value.absent(),
    this.parentCategoryId = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.colorToken = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserCategoriesCompanion.insert({
    required String id,
    required String parentCategoryId,
    required String name,
    this.icon = const Value.absent(),
    this.colorToken = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       parentCategoryId = Value(parentCategoryId),
       name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<UserCategory> custom({
    Expression<String>? id,
    Expression<String>? parentCategoryId,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<String>? colorToken,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? version,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (parentCategoryId != null) 'parent_category_id': parentCategoryId,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (colorToken != null) 'color_token': colorToken,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (version != null) 'version': version,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserCategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? parentCategoryId,
    Value<String>? name,
    Value<String?>? icon,
    Value<String?>? colorToken,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? version,
    Value<int>? rowid,
  }) {
    return UserCategoriesCompanion(
      id: id ?? this.id,
      parentCategoryId: parentCategoryId ?? this.parentCategoryId,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      colorToken: colorToken ?? this.colorToken,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      version: version ?? this.version,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (parentCategoryId.present) {
      map['parent_category_id'] = Variable<String>(parentCategoryId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colorToken.present) {
      map['color_token'] = Variable<String>(colorToken.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('parentCategoryId: $parentCategoryId, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorToken: $colorToken, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('version: $version, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TemplateBundlesTable extends TemplateBundles
    with TableInfo<$TemplateBundlesTable, TemplateBundle> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TemplateBundlesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _taxonomyVersionMeta = const VerificationMeta(
    'taxonomyVersion',
  );
  @override
  late final GeneratedColumn<int> taxonomyVersion = GeneratedColumn<int>(
    'taxonomy_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bundleJsonMeta = const VerificationMeta(
    'bundleJson',
  );
  @override
  late final GeneratedColumn<String> bundleJson = GeneratedColumn<String>(
    'bundle_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _signatureMeta = const VerificationMeta(
    'signature',
  );
  @override
  late final GeneratedColumn<String> signature = GeneratedColumn<String>(
    'signature',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _keyIdMeta = const VerificationMeta('keyId');
  @override
  late final GeneratedColumn<String> keyId = GeneratedColumn<String>(
    'key_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verifiedAtMeta = const VerificationMeta(
    'verifiedAt',
  );
  @override
  late final GeneratedColumn<int> verifiedAt = GeneratedColumn<int>(
    'verified_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<int> isActive = GeneratedColumn<int>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    version,
    taxonomyVersion,
    bundleJson,
    signature,
    keyId,
    verifiedAt,
    isActive,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'template_bundles';
  @override
  VerificationContext validateIntegrity(
    Insertable<TemplateBundle> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('taxonomy_version')) {
      context.handle(
        _taxonomyVersionMeta,
        taxonomyVersion.isAcceptableOrUnknown(
          data['taxonomy_version']!,
          _taxonomyVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_taxonomyVersionMeta);
    }
    if (data.containsKey('bundle_json')) {
      context.handle(
        _bundleJsonMeta,
        bundleJson.isAcceptableOrUnknown(data['bundle_json']!, _bundleJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_bundleJsonMeta);
    }
    if (data.containsKey('signature')) {
      context.handle(
        _signatureMeta,
        signature.isAcceptableOrUnknown(data['signature']!, _signatureMeta),
      );
    } else if (isInserting) {
      context.missing(_signatureMeta);
    }
    if (data.containsKey('key_id')) {
      context.handle(
        _keyIdMeta,
        keyId.isAcceptableOrUnknown(data['key_id']!, _keyIdMeta),
      );
    } else if (isInserting) {
      context.missing(_keyIdMeta);
    }
    if (data.containsKey('verified_at')) {
      context.handle(
        _verifiedAtMeta,
        verifiedAt.isAcceptableOrUnknown(data['verified_at']!, _verifiedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_verifiedAtMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    } else if (isInserting) {
      context.missing(_isActiveMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {version};
  @override
  TemplateBundle map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TemplateBundle(
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      taxonomyVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}taxonomy_version'],
      )!,
      bundleJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bundle_json'],
      )!,
      signature: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}signature'],
      )!,
      keyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key_id'],
      )!,
      verifiedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}verified_at'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $TemplateBundlesTable createAlias(String alias) {
    return $TemplateBundlesTable(attachedDatabase, alias);
  }
}

class TemplateBundle extends DataClass implements Insertable<TemplateBundle> {
  final int version;
  final int taxonomyVersion;
  final String bundleJson;
  final String signature;
  final String keyId;
  final int verifiedAt;
  final int isActive;
  const TemplateBundle({
    required this.version,
    required this.taxonomyVersion,
    required this.bundleJson,
    required this.signature,
    required this.keyId,
    required this.verifiedAt,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['taxonomy_version'] = Variable<int>(taxonomyVersion);
    map['bundle_json'] = Variable<String>(bundleJson);
    map['signature'] = Variable<String>(signature);
    map['key_id'] = Variable<String>(keyId);
    map['verified_at'] = Variable<int>(verifiedAt);
    map['is_active'] = Variable<int>(isActive);
    return map;
  }

  TemplateBundlesCompanion toCompanion(bool nullToAbsent) {
    return TemplateBundlesCompanion(
      version: Value(version),
      taxonomyVersion: Value(taxonomyVersion),
      bundleJson: Value(bundleJson),
      signature: Value(signature),
      keyId: Value(keyId),
      verifiedAt: Value(verifiedAt),
      isActive: Value(isActive),
    );
  }

  factory TemplateBundle.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TemplateBundle(
      version: serializer.fromJson<int>(json['version']),
      taxonomyVersion: serializer.fromJson<int>(json['taxonomyVersion']),
      bundleJson: serializer.fromJson<String>(json['bundleJson']),
      signature: serializer.fromJson<String>(json['signature']),
      keyId: serializer.fromJson<String>(json['keyId']),
      verifiedAt: serializer.fromJson<int>(json['verifiedAt']),
      isActive: serializer.fromJson<int>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'taxonomyVersion': serializer.toJson<int>(taxonomyVersion),
      'bundleJson': serializer.toJson<String>(bundleJson),
      'signature': serializer.toJson<String>(signature),
      'keyId': serializer.toJson<String>(keyId),
      'verifiedAt': serializer.toJson<int>(verifiedAt),
      'isActive': serializer.toJson<int>(isActive),
    };
  }

  TemplateBundle copyWith({
    int? version,
    int? taxonomyVersion,
    String? bundleJson,
    String? signature,
    String? keyId,
    int? verifiedAt,
    int? isActive,
  }) => TemplateBundle(
    version: version ?? this.version,
    taxonomyVersion: taxonomyVersion ?? this.taxonomyVersion,
    bundleJson: bundleJson ?? this.bundleJson,
    signature: signature ?? this.signature,
    keyId: keyId ?? this.keyId,
    verifiedAt: verifiedAt ?? this.verifiedAt,
    isActive: isActive ?? this.isActive,
  );
  TemplateBundle copyWithCompanion(TemplateBundlesCompanion data) {
    return TemplateBundle(
      version: data.version.present ? data.version.value : this.version,
      taxonomyVersion: data.taxonomyVersion.present
          ? data.taxonomyVersion.value
          : this.taxonomyVersion,
      bundleJson: data.bundleJson.present
          ? data.bundleJson.value
          : this.bundleJson,
      signature: data.signature.present ? data.signature.value : this.signature,
      keyId: data.keyId.present ? data.keyId.value : this.keyId,
      verifiedAt: data.verifiedAt.present
          ? data.verifiedAt.value
          : this.verifiedAt,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TemplateBundle(')
          ..write('version: $version, ')
          ..write('taxonomyVersion: $taxonomyVersion, ')
          ..write('bundleJson: $bundleJson, ')
          ..write('signature: $signature, ')
          ..write('keyId: $keyId, ')
          ..write('verifiedAt: $verifiedAt, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    version,
    taxonomyVersion,
    bundleJson,
    signature,
    keyId,
    verifiedAt,
    isActive,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TemplateBundle &&
          other.version == this.version &&
          other.taxonomyVersion == this.taxonomyVersion &&
          other.bundleJson == this.bundleJson &&
          other.signature == this.signature &&
          other.keyId == this.keyId &&
          other.verifiedAt == this.verifiedAt &&
          other.isActive == this.isActive);
}

class TemplateBundlesCompanion extends UpdateCompanion<TemplateBundle> {
  final Value<int> version;
  final Value<int> taxonomyVersion;
  final Value<String> bundleJson;
  final Value<String> signature;
  final Value<String> keyId;
  final Value<int> verifiedAt;
  final Value<int> isActive;
  const TemplateBundlesCompanion({
    this.version = const Value.absent(),
    this.taxonomyVersion = const Value.absent(),
    this.bundleJson = const Value.absent(),
    this.signature = const Value.absent(),
    this.keyId = const Value.absent(),
    this.verifiedAt = const Value.absent(),
    this.isActive = const Value.absent(),
  });
  TemplateBundlesCompanion.insert({
    this.version = const Value.absent(),
    required int taxonomyVersion,
    required String bundleJson,
    required String signature,
    required String keyId,
    required int verifiedAt,
    required int isActive,
  }) : taxonomyVersion = Value(taxonomyVersion),
       bundleJson = Value(bundleJson),
       signature = Value(signature),
       keyId = Value(keyId),
       verifiedAt = Value(verifiedAt),
       isActive = Value(isActive);
  static Insertable<TemplateBundle> custom({
    Expression<int>? version,
    Expression<int>? taxonomyVersion,
    Expression<String>? bundleJson,
    Expression<String>? signature,
    Expression<String>? keyId,
    Expression<int>? verifiedAt,
    Expression<int>? isActive,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (taxonomyVersion != null) 'taxonomy_version': taxonomyVersion,
      if (bundleJson != null) 'bundle_json': bundleJson,
      if (signature != null) 'signature': signature,
      if (keyId != null) 'key_id': keyId,
      if (verifiedAt != null) 'verified_at': verifiedAt,
      if (isActive != null) 'is_active': isActive,
    });
  }

  TemplateBundlesCompanion copyWith({
    Value<int>? version,
    Value<int>? taxonomyVersion,
    Value<String>? bundleJson,
    Value<String>? signature,
    Value<String>? keyId,
    Value<int>? verifiedAt,
    Value<int>? isActive,
  }) {
    return TemplateBundlesCompanion(
      version: version ?? this.version,
      taxonomyVersion: taxonomyVersion ?? this.taxonomyVersion,
      bundleJson: bundleJson ?? this.bundleJson,
      signature: signature ?? this.signature,
      keyId: keyId ?? this.keyId,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (taxonomyVersion.present) {
      map['taxonomy_version'] = Variable<int>(taxonomyVersion.value);
    }
    if (bundleJson.present) {
      map['bundle_json'] = Variable<String>(bundleJson.value);
    }
    if (signature.present) {
      map['signature'] = Variable<String>(signature.value);
    }
    if (keyId.present) {
      map['key_id'] = Variable<String>(keyId.value);
    }
    if (verifiedAt.present) {
      map['verified_at'] = Variable<int>(verifiedAt.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<int>(isActive.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TemplateBundlesCompanion(')
          ..write('version: $version, ')
          ..write('taxonomyVersion: $taxonomyVersion, ')
          ..write('bundleJson: $bundleJson, ')
          ..write('signature: $signature, ')
          ..write('keyId: $keyId, ')
          ..write('verifiedAt: $verifiedAt, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }
}

class $RawMessagesTable extends RawMessages
    with TableInfo<$RawMessagesTable, RawMessage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RawMessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentHashMeta = const VerificationMeta(
    'contentHash',
  );
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _channelMeta = const VerificationMeta(
    'channel',
  );
  @override
  late final GeneratedColumn<String> channel = GeneratedColumn<String>(
    'channel',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderMeta = const VerificationMeta('sender');
  @override
  late final GeneratedColumn<String> sender = GeneratedColumn<String>(
    'sender',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  @override
  late final GeneratedColumn<int> receivedAt = GeneratedColumn<int>(
    'received_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parseStatusMeta = const VerificationMeta(
    'parseStatus',
  );
  @override
  late final GeneratedColumn<String> parseStatus = GeneratedColumn<String>(
    'parse_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bundleVersionMeta = const VerificationMeta(
    'bundleVersion',
  );
  @override
  late final GeneratedColumn<int> bundleVersion = GeneratedColumn<int>(
    'bundle_version',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES template_bundles (version)',
    ),
  );
  static const VerificationMeta _purgeAfterMeta = const VerificationMeta(
    'purgeAfter',
  );
  @override
  late final GeneratedColumn<int> purgeAfter = GeneratedColumn<int>(
    'purge_after',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _purgedAtMeta = const VerificationMeta(
    'purgedAt',
  );
  @override
  late final GeneratedColumn<int> purgedAt = GeneratedColumn<int>(
    'purged_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    contentHash,
    channel,
    sender,
    body,
    receivedAt,
    parseStatus,
    templateId,
    bundleVersion,
    purgeAfter,
    purgedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'raw_messages';
  @override
  VerificationContext validateIntegrity(
    Insertable<RawMessage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(
          data['content_hash']!,
          _contentHashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentHashMeta);
    }
    if (data.containsKey('channel')) {
      context.handle(
        _channelMeta,
        channel.isAcceptableOrUnknown(data['channel']!, _channelMeta),
      );
    } else if (isInserting) {
      context.missing(_channelMeta);
    }
    if (data.containsKey('sender')) {
      context.handle(
        _senderMeta,
        sender.isAcceptableOrUnknown(data['sender']!, _senderMeta),
      );
    } else if (isInserting) {
      context.missing(_senderMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_receivedAtMeta);
    }
    if (data.containsKey('parse_status')) {
      context.handle(
        _parseStatusMeta,
        parseStatus.isAcceptableOrUnknown(
          data['parse_status']!,
          _parseStatusMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_parseStatusMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    }
    if (data.containsKey('bundle_version')) {
      context.handle(
        _bundleVersionMeta,
        bundleVersion.isAcceptableOrUnknown(
          data['bundle_version']!,
          _bundleVersionMeta,
        ),
      );
    }
    if (data.containsKey('purge_after')) {
      context.handle(
        _purgeAfterMeta,
        purgeAfter.isAcceptableOrUnknown(data['purge_after']!, _purgeAfterMeta),
      );
    } else if (isInserting) {
      context.missing(_purgeAfterMeta);
    }
    if (data.containsKey('purged_at')) {
      context.handle(
        _purgedAtMeta,
        purgedAt.isAcceptableOrUnknown(data['purged_at']!, _purgedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RawMessage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RawMessage(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      )!,
      channel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}channel'],
      )!,
      sender: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      ),
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_at'],
      )!,
      parseStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parse_status'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      ),
      bundleVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bundle_version'],
      ),
      purgeAfter: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}purge_after'],
      )!,
      purgedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}purged_at'],
      ),
    );
  }

  @override
  $RawMessagesTable createAlias(String alias) {
    return $RawMessagesTable(attachedDatabase, alias);
  }
}

class RawMessage extends DataClass implements Insertable<RawMessage> {
  final String id;
  final String contentHash;
  final String channel;
  final String sender;
  final String? body;
  final int receivedAt;
  final String parseStatus;
  final String? templateId;
  final int? bundleVersion;
  final int purgeAfter;
  final int? purgedAt;
  const RawMessage({
    required this.id,
    required this.contentHash,
    required this.channel,
    required this.sender,
    this.body,
    required this.receivedAt,
    required this.parseStatus,
    this.templateId,
    this.bundleVersion,
    required this.purgeAfter,
    this.purgedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['content_hash'] = Variable<String>(contentHash);
    map['channel'] = Variable<String>(channel);
    map['sender'] = Variable<String>(sender);
    if (!nullToAbsent || body != null) {
      map['body'] = Variable<String>(body);
    }
    map['received_at'] = Variable<int>(receivedAt);
    map['parse_status'] = Variable<String>(parseStatus);
    if (!nullToAbsent || templateId != null) {
      map['template_id'] = Variable<String>(templateId);
    }
    if (!nullToAbsent || bundleVersion != null) {
      map['bundle_version'] = Variable<int>(bundleVersion);
    }
    map['purge_after'] = Variable<int>(purgeAfter);
    if (!nullToAbsent || purgedAt != null) {
      map['purged_at'] = Variable<int>(purgedAt);
    }
    return map;
  }

  RawMessagesCompanion toCompanion(bool nullToAbsent) {
    return RawMessagesCompanion(
      id: Value(id),
      contentHash: Value(contentHash),
      channel: Value(channel),
      sender: Value(sender),
      body: body == null && nullToAbsent ? const Value.absent() : Value(body),
      receivedAt: Value(receivedAt),
      parseStatus: Value(parseStatus),
      templateId: templateId == null && nullToAbsent
          ? const Value.absent()
          : Value(templateId),
      bundleVersion: bundleVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(bundleVersion),
      purgeAfter: Value(purgeAfter),
      purgedAt: purgedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(purgedAt),
    );
  }

  factory RawMessage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RawMessage(
      id: serializer.fromJson<String>(json['id']),
      contentHash: serializer.fromJson<String>(json['contentHash']),
      channel: serializer.fromJson<String>(json['channel']),
      sender: serializer.fromJson<String>(json['sender']),
      body: serializer.fromJson<String?>(json['body']),
      receivedAt: serializer.fromJson<int>(json['receivedAt']),
      parseStatus: serializer.fromJson<String>(json['parseStatus']),
      templateId: serializer.fromJson<String?>(json['templateId']),
      bundleVersion: serializer.fromJson<int?>(json['bundleVersion']),
      purgeAfter: serializer.fromJson<int>(json['purgeAfter']),
      purgedAt: serializer.fromJson<int?>(json['purgedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'contentHash': serializer.toJson<String>(contentHash),
      'channel': serializer.toJson<String>(channel),
      'sender': serializer.toJson<String>(sender),
      'body': serializer.toJson<String?>(body),
      'receivedAt': serializer.toJson<int>(receivedAt),
      'parseStatus': serializer.toJson<String>(parseStatus),
      'templateId': serializer.toJson<String?>(templateId),
      'bundleVersion': serializer.toJson<int?>(bundleVersion),
      'purgeAfter': serializer.toJson<int>(purgeAfter),
      'purgedAt': serializer.toJson<int?>(purgedAt),
    };
  }

  RawMessage copyWith({
    String? id,
    String? contentHash,
    String? channel,
    String? sender,
    Value<String?> body = const Value.absent(),
    int? receivedAt,
    String? parseStatus,
    Value<String?> templateId = const Value.absent(),
    Value<int?> bundleVersion = const Value.absent(),
    int? purgeAfter,
    Value<int?> purgedAt = const Value.absent(),
  }) => RawMessage(
    id: id ?? this.id,
    contentHash: contentHash ?? this.contentHash,
    channel: channel ?? this.channel,
    sender: sender ?? this.sender,
    body: body.present ? body.value : this.body,
    receivedAt: receivedAt ?? this.receivedAt,
    parseStatus: parseStatus ?? this.parseStatus,
    templateId: templateId.present ? templateId.value : this.templateId,
    bundleVersion: bundleVersion.present
        ? bundleVersion.value
        : this.bundleVersion,
    purgeAfter: purgeAfter ?? this.purgeAfter,
    purgedAt: purgedAt.present ? purgedAt.value : this.purgedAt,
  );
  RawMessage copyWithCompanion(RawMessagesCompanion data) {
    return RawMessage(
      id: data.id.present ? data.id.value : this.id,
      contentHash: data.contentHash.present
          ? data.contentHash.value
          : this.contentHash,
      channel: data.channel.present ? data.channel.value : this.channel,
      sender: data.sender.present ? data.sender.value : this.sender,
      body: data.body.present ? data.body.value : this.body,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
      parseStatus: data.parseStatus.present
          ? data.parseStatus.value
          : this.parseStatus,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      bundleVersion: data.bundleVersion.present
          ? data.bundleVersion.value
          : this.bundleVersion,
      purgeAfter: data.purgeAfter.present
          ? data.purgeAfter.value
          : this.purgeAfter,
      purgedAt: data.purgedAt.present ? data.purgedAt.value : this.purgedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RawMessage(')
          ..write('id: $id, ')
          ..write('contentHash: $contentHash, ')
          ..write('channel: $channel, ')
          ..write('sender: $sender, ')
          ..write('body: $body, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('parseStatus: $parseStatus, ')
          ..write('templateId: $templateId, ')
          ..write('bundleVersion: $bundleVersion, ')
          ..write('purgeAfter: $purgeAfter, ')
          ..write('purgedAt: $purgedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    contentHash,
    channel,
    sender,
    body,
    receivedAt,
    parseStatus,
    templateId,
    bundleVersion,
    purgeAfter,
    purgedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RawMessage &&
          other.id == this.id &&
          other.contentHash == this.contentHash &&
          other.channel == this.channel &&
          other.sender == this.sender &&
          other.body == this.body &&
          other.receivedAt == this.receivedAt &&
          other.parseStatus == this.parseStatus &&
          other.templateId == this.templateId &&
          other.bundleVersion == this.bundleVersion &&
          other.purgeAfter == this.purgeAfter &&
          other.purgedAt == this.purgedAt);
}

class RawMessagesCompanion extends UpdateCompanion<RawMessage> {
  final Value<String> id;
  final Value<String> contentHash;
  final Value<String> channel;
  final Value<String> sender;
  final Value<String?> body;
  final Value<int> receivedAt;
  final Value<String> parseStatus;
  final Value<String?> templateId;
  final Value<int?> bundleVersion;
  final Value<int> purgeAfter;
  final Value<int?> purgedAt;
  final Value<int> rowid;
  const RawMessagesCompanion({
    this.id = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.channel = const Value.absent(),
    this.sender = const Value.absent(),
    this.body = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.parseStatus = const Value.absent(),
    this.templateId = const Value.absent(),
    this.bundleVersion = const Value.absent(),
    this.purgeAfter = const Value.absent(),
    this.purgedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RawMessagesCompanion.insert({
    required String id,
    required String contentHash,
    required String channel,
    required String sender,
    this.body = const Value.absent(),
    required int receivedAt,
    required String parseStatus,
    this.templateId = const Value.absent(),
    this.bundleVersion = const Value.absent(),
    required int purgeAfter,
    this.purgedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       contentHash = Value(contentHash),
       channel = Value(channel),
       sender = Value(sender),
       receivedAt = Value(receivedAt),
       parseStatus = Value(parseStatus),
       purgeAfter = Value(purgeAfter);
  static Insertable<RawMessage> custom({
    Expression<String>? id,
    Expression<String>? contentHash,
    Expression<String>? channel,
    Expression<String>? sender,
    Expression<String>? body,
    Expression<int>? receivedAt,
    Expression<String>? parseStatus,
    Expression<String>? templateId,
    Expression<int>? bundleVersion,
    Expression<int>? purgeAfter,
    Expression<int>? purgedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contentHash != null) 'content_hash': contentHash,
      if (channel != null) 'channel': channel,
      if (sender != null) 'sender': sender,
      if (body != null) 'body': body,
      if (receivedAt != null) 'received_at': receivedAt,
      if (parseStatus != null) 'parse_status': parseStatus,
      if (templateId != null) 'template_id': templateId,
      if (bundleVersion != null) 'bundle_version': bundleVersion,
      if (purgeAfter != null) 'purge_after': purgeAfter,
      if (purgedAt != null) 'purged_at': purgedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RawMessagesCompanion copyWith({
    Value<String>? id,
    Value<String>? contentHash,
    Value<String>? channel,
    Value<String>? sender,
    Value<String?>? body,
    Value<int>? receivedAt,
    Value<String>? parseStatus,
    Value<String?>? templateId,
    Value<int?>? bundleVersion,
    Value<int>? purgeAfter,
    Value<int?>? purgedAt,
    Value<int>? rowid,
  }) {
    return RawMessagesCompanion(
      id: id ?? this.id,
      contentHash: contentHash ?? this.contentHash,
      channel: channel ?? this.channel,
      sender: sender ?? this.sender,
      body: body ?? this.body,
      receivedAt: receivedAt ?? this.receivedAt,
      parseStatus: parseStatus ?? this.parseStatus,
      templateId: templateId ?? this.templateId,
      bundleVersion: bundleVersion ?? this.bundleVersion,
      purgeAfter: purgeAfter ?? this.purgeAfter,
      purgedAt: purgedAt ?? this.purgedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    if (channel.present) {
      map['channel'] = Variable<String>(channel.value);
    }
    if (sender.present) {
      map['sender'] = Variable<String>(sender.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<int>(receivedAt.value);
    }
    if (parseStatus.present) {
      map['parse_status'] = Variable<String>(parseStatus.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (bundleVersion.present) {
      map['bundle_version'] = Variable<int>(bundleVersion.value);
    }
    if (purgeAfter.present) {
      map['purge_after'] = Variable<int>(purgeAfter.value);
    }
    if (purgedAt.present) {
      map['purged_at'] = Variable<int>(purgedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RawMessagesCompanion(')
          ..write('id: $id, ')
          ..write('contentHash: $contentHash, ')
          ..write('channel: $channel, ')
          ..write('sender: $sender, ')
          ..write('body: $body, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('parseStatus: $parseStatus, ')
          ..write('templateId: $templateId, ')
          ..write('bundleVersion: $bundleVersion, ')
          ..write('purgeAfter: $purgeAfter, ')
          ..write('purgedAt: $purgedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionsTable extends Transactions
    with TableInfo<$TransactionsTable, Transaction> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<int> occurredAt = GeneratedColumn<int>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _capturedAtMeta = const VerificationMeta(
    'capturedAt',
  );
  @override
  late final GeneratedColumn<int> capturedAt = GeneratedColumn<int>(
    'captured_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('IRR'),
  );
  static const VerificationMeta _directionMeta = const VerificationMeta(
    'direction',
  );
  @override
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
    'direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _merchantTextMeta = const VerificationMeta(
    'merchantText',
  );
  @override
  late final GeneratedColumn<String> merchantText = GeneratedColumn<String>(
    'merchant_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _merchantKeyMeta = const VerificationMeta(
    'merchantKey',
  );
  @override
  late final GeneratedColumn<String> merchantKey = GeneratedColumn<String>(
    'merchant_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _counterpartyNameMeta = const VerificationMeta(
    'counterpartyName',
  );
  @override
  late final GeneratedColumn<String> counterpartyName = GeneratedColumn<String>(
    'counterparty_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenceCodeMeta = const VerificationMeta(
    'referenceCode',
  );
  @override
  late final GeneratedColumn<String> referenceCode = GeneratedColumn<String>(
    'reference_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES taxonomy_categories (id)',
    ),
  );
  static const VerificationMeta _userCategoryIdMeta = const VerificationMeta(
    'userCategoryId',
  );
  @override
  late final GeneratedColumn<String> userCategoryId = GeneratedColumn<String>(
    'user_category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES user_categories (id)',
    ),
  );
  static const VerificationMeta _classLevelMeta = const VerificationMeta(
    'classLevel',
  );
  @override
  late final GeneratedColumn<String> classLevel = GeneratedColumn<String>(
    'class_level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('none'),
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta(
    'confidence',
  );
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modelIdMeta = const VerificationMeta(
    'modelId',
  );
  @override
  late final GeneratedColumn<String> modelId = GeneratedColumn<String>(
    'model_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _promptVersionMeta = const VerificationMeta(
    'promptVersion',
  );
  @override
  late final GeneratedColumn<String> promptVersion = GeneratedColumn<String>(
    'prompt_version',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _alternativesJsonMeta = const VerificationMeta(
    'alternativesJson',
  );
  @override
  late final GeneratedColumn<String> alternativesJson = GeneratedColumn<String>(
    'alternatives_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fingerprintMeta = const VerificationMeta(
    'fingerprint',
  );
  @override
  late final GeneratedColumn<String> fingerprint = GeneratedColumn<String>(
    'fingerprint',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transferGroupIdMeta = const VerificationMeta(
    'transferGroupId',
  );
  @override
  late final GeneratedColumn<String> transferGroupId = GeneratedColumn<String>(
    'transfer_group_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isInternalTransferMeta =
      const VerificationMeta('isInternalTransfer');
  @override
  late final GeneratedColumn<int> isInternalTransfer = GeneratedColumn<int>(
    'is_internal_transfer',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isExcludedMeta = const VerificationMeta(
    'isExcluded',
  );
  @override
  late final GeneratedColumn<int> isExcluded = GeneratedColumn<int>(
    'is_excluded',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isBusinessMeta = const VerificationMeta(
    'isBusiness',
  );
  @override
  late final GeneratedColumn<int> isBusiness = GeneratedColumn<int>(
    'is_business',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _balanceAfterMinorMeta = const VerificationMeta(
    'balanceAfterMinor',
  );
  @override
  late final GeneratedColumn<int> balanceAfterMinor = GeneratedColumn<int>(
    'balance_after_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rawMessageIdMeta = const VerificationMeta(
    'rawMessageId',
  );
  @override
  late final GeneratedColumn<String> rawMessageId = GeneratedColumn<String>(
    'raw_message_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES raw_messages (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    occurredAt,
    capturedAt,
    amountMinor,
    currency,
    direction,
    type,
    merchantText,
    merchantKey,
    counterpartyName,
    referenceCode,
    categoryId,
    userCategoryId,
    classLevel,
    confidence,
    modelId,
    promptVersion,
    alternativesJson,
    status,
    source,
    fingerprint,
    transferGroupId,
    isInternalTransfer,
    isExcluded,
    isBusiness,
    note,
    balanceAfterMinor,
    rawMessageId,
    createdAt,
    updatedAt,
    deletedAt,
    version,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Transaction> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('captured_at')) {
      context.handle(
        _capturedAtMeta,
        capturedAt.isAcceptableOrUnknown(data['captured_at']!, _capturedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_capturedAtMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('direction')) {
      context.handle(
        _directionMeta,
        direction.isAcceptableOrUnknown(data['direction']!, _directionMeta),
      );
    } else if (isInserting) {
      context.missing(_directionMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('merchant_text')) {
      context.handle(
        _merchantTextMeta,
        merchantText.isAcceptableOrUnknown(
          data['merchant_text']!,
          _merchantTextMeta,
        ),
      );
    }
    if (data.containsKey('merchant_key')) {
      context.handle(
        _merchantKeyMeta,
        merchantKey.isAcceptableOrUnknown(
          data['merchant_key']!,
          _merchantKeyMeta,
        ),
      );
    }
    if (data.containsKey('counterparty_name')) {
      context.handle(
        _counterpartyNameMeta,
        counterpartyName.isAcceptableOrUnknown(
          data['counterparty_name']!,
          _counterpartyNameMeta,
        ),
      );
    }
    if (data.containsKey('reference_code')) {
      context.handle(
        _referenceCodeMeta,
        referenceCode.isAcceptableOrUnknown(
          data['reference_code']!,
          _referenceCodeMeta,
        ),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('user_category_id')) {
      context.handle(
        _userCategoryIdMeta,
        userCategoryId.isAcceptableOrUnknown(
          data['user_category_id']!,
          _userCategoryIdMeta,
        ),
      );
    }
    if (data.containsKey('class_level')) {
      context.handle(
        _classLevelMeta,
        classLevel.isAcceptableOrUnknown(data['class_level']!, _classLevelMeta),
      );
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    }
    if (data.containsKey('model_id')) {
      context.handle(
        _modelIdMeta,
        modelId.isAcceptableOrUnknown(data['model_id']!, _modelIdMeta),
      );
    }
    if (data.containsKey('prompt_version')) {
      context.handle(
        _promptVersionMeta,
        promptVersion.isAcceptableOrUnknown(
          data['prompt_version']!,
          _promptVersionMeta,
        ),
      );
    }
    if (data.containsKey('alternatives_json')) {
      context.handle(
        _alternativesJsonMeta,
        alternativesJson.isAcceptableOrUnknown(
          data['alternatives_json']!,
          _alternativesJsonMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('fingerprint')) {
      context.handle(
        _fingerprintMeta,
        fingerprint.isAcceptableOrUnknown(
          data['fingerprint']!,
          _fingerprintMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fingerprintMeta);
    }
    if (data.containsKey('transfer_group_id')) {
      context.handle(
        _transferGroupIdMeta,
        transferGroupId.isAcceptableOrUnknown(
          data['transfer_group_id']!,
          _transferGroupIdMeta,
        ),
      );
    }
    if (data.containsKey('is_internal_transfer')) {
      context.handle(
        _isInternalTransferMeta,
        isInternalTransfer.isAcceptableOrUnknown(
          data['is_internal_transfer']!,
          _isInternalTransferMeta,
        ),
      );
    }
    if (data.containsKey('is_excluded')) {
      context.handle(
        _isExcludedMeta,
        isExcluded.isAcceptableOrUnknown(data['is_excluded']!, _isExcludedMeta),
      );
    }
    if (data.containsKey('is_business')) {
      context.handle(
        _isBusinessMeta,
        isBusiness.isAcceptableOrUnknown(data['is_business']!, _isBusinessMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('balance_after_minor')) {
      context.handle(
        _balanceAfterMinorMeta,
        balanceAfterMinor.isAcceptableOrUnknown(
          data['balance_after_minor']!,
          _balanceAfterMinorMeta,
        ),
      );
    }
    if (data.containsKey('raw_message_id')) {
      context.handle(
        _rawMessageIdMeta,
        rawMessageId.isAcceptableOrUnknown(
          data['raw_message_id']!,
          _rawMessageIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Transaction map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Transaction(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}occurred_at'],
      )!,
      capturedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}captured_at'],
      )!,
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      direction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}direction'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      merchantText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant_text'],
      ),
      merchantKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant_key'],
      ),
      counterpartyName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterparty_name'],
      ),
      referenceCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference_code'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      userCategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_category_id'],
      ),
      classLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}class_level'],
      )!,
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}confidence'],
      ),
      modelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_id'],
      ),
      promptVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prompt_version'],
      ),
      alternativesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alternatives_json'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      fingerprint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fingerprint'],
      )!,
      transferGroupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transfer_group_id'],
      ),
      isInternalTransfer: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_internal_transfer'],
      )!,
      isExcluded: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_excluded'],
      )!,
      isBusiness: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_business'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      balanceAfterMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}balance_after_minor'],
      ),
      rawMessageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_message_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }
}

class Transaction extends DataClass implements Insertable<Transaction> {
  final String id;
  final String? accountId;
  final int occurredAt;
  final int capturedAt;
  final int amountMinor;
  final String currency;
  final String direction;
  final String type;
  final String? merchantText;
  final String? merchantKey;
  final String? counterpartyName;
  final String? referenceCode;
  final String? categoryId;
  final String? userCategoryId;
  final String classLevel;
  final double? confidence;
  final String? modelId;
  final String? promptVersion;
  final String? alternativesJson;
  final String status;
  final String source;
  final String fingerprint;
  final String? transferGroupId;
  final int isInternalTransfer;
  final int isExcluded;
  final int isBusiness;
  final String? note;
  final int? balanceAfterMinor;
  final String? rawMessageId;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final int version;
  const Transaction({
    required this.id,
    this.accountId,
    required this.occurredAt,
    required this.capturedAt,
    required this.amountMinor,
    required this.currency,
    required this.direction,
    required this.type,
    this.merchantText,
    this.merchantKey,
    this.counterpartyName,
    this.referenceCode,
    this.categoryId,
    this.userCategoryId,
    required this.classLevel,
    this.confidence,
    this.modelId,
    this.promptVersion,
    this.alternativesJson,
    required this.status,
    required this.source,
    required this.fingerprint,
    this.transferGroupId,
    required this.isInternalTransfer,
    required this.isExcluded,
    required this.isBusiness,
    this.note,
    this.balanceAfterMinor,
    this.rawMessageId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.version,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    map['occurred_at'] = Variable<int>(occurredAt);
    map['captured_at'] = Variable<int>(capturedAt);
    map['amount_minor'] = Variable<int>(amountMinor);
    map['currency'] = Variable<String>(currency);
    map['direction'] = Variable<String>(direction);
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || merchantText != null) {
      map['merchant_text'] = Variable<String>(merchantText);
    }
    if (!nullToAbsent || merchantKey != null) {
      map['merchant_key'] = Variable<String>(merchantKey);
    }
    if (!nullToAbsent || counterpartyName != null) {
      map['counterparty_name'] = Variable<String>(counterpartyName);
    }
    if (!nullToAbsent || referenceCode != null) {
      map['reference_code'] = Variable<String>(referenceCode);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || userCategoryId != null) {
      map['user_category_id'] = Variable<String>(userCategoryId);
    }
    map['class_level'] = Variable<String>(classLevel);
    if (!nullToAbsent || confidence != null) {
      map['confidence'] = Variable<double>(confidence);
    }
    if (!nullToAbsent || modelId != null) {
      map['model_id'] = Variable<String>(modelId);
    }
    if (!nullToAbsent || promptVersion != null) {
      map['prompt_version'] = Variable<String>(promptVersion);
    }
    if (!nullToAbsent || alternativesJson != null) {
      map['alternatives_json'] = Variable<String>(alternativesJson);
    }
    map['status'] = Variable<String>(status);
    map['source'] = Variable<String>(source);
    map['fingerprint'] = Variable<String>(fingerprint);
    if (!nullToAbsent || transferGroupId != null) {
      map['transfer_group_id'] = Variable<String>(transferGroupId);
    }
    map['is_internal_transfer'] = Variable<int>(isInternalTransfer);
    map['is_excluded'] = Variable<int>(isExcluded);
    map['is_business'] = Variable<int>(isBusiness);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || balanceAfterMinor != null) {
      map['balance_after_minor'] = Variable<int>(balanceAfterMinor);
    }
    if (!nullToAbsent || rawMessageId != null) {
      map['raw_message_id'] = Variable<String>(rawMessageId);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['version'] = Variable<int>(version);
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      occurredAt: Value(occurredAt),
      capturedAt: Value(capturedAt),
      amountMinor: Value(amountMinor),
      currency: Value(currency),
      direction: Value(direction),
      type: Value(type),
      merchantText: merchantText == null && nullToAbsent
          ? const Value.absent()
          : Value(merchantText),
      merchantKey: merchantKey == null && nullToAbsent
          ? const Value.absent()
          : Value(merchantKey),
      counterpartyName: counterpartyName == null && nullToAbsent
          ? const Value.absent()
          : Value(counterpartyName),
      referenceCode: referenceCode == null && nullToAbsent
          ? const Value.absent()
          : Value(referenceCode),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      userCategoryId: userCategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(userCategoryId),
      classLevel: Value(classLevel),
      confidence: confidence == null && nullToAbsent
          ? const Value.absent()
          : Value(confidence),
      modelId: modelId == null && nullToAbsent
          ? const Value.absent()
          : Value(modelId),
      promptVersion: promptVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(promptVersion),
      alternativesJson: alternativesJson == null && nullToAbsent
          ? const Value.absent()
          : Value(alternativesJson),
      status: Value(status),
      source: Value(source),
      fingerprint: Value(fingerprint),
      transferGroupId: transferGroupId == null && nullToAbsent
          ? const Value.absent()
          : Value(transferGroupId),
      isInternalTransfer: Value(isInternalTransfer),
      isExcluded: Value(isExcluded),
      isBusiness: Value(isBusiness),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      balanceAfterMinor: balanceAfterMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(balanceAfterMinor),
      rawMessageId: rawMessageId == null && nullToAbsent
          ? const Value.absent()
          : Value(rawMessageId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      version: Value(version),
    );
  }

  factory Transaction.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Transaction(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      occurredAt: serializer.fromJson<int>(json['occurredAt']),
      capturedAt: serializer.fromJson<int>(json['capturedAt']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      currency: serializer.fromJson<String>(json['currency']),
      direction: serializer.fromJson<String>(json['direction']),
      type: serializer.fromJson<String>(json['type']),
      merchantText: serializer.fromJson<String?>(json['merchantText']),
      merchantKey: serializer.fromJson<String?>(json['merchantKey']),
      counterpartyName: serializer.fromJson<String?>(json['counterpartyName']),
      referenceCode: serializer.fromJson<String?>(json['referenceCode']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      userCategoryId: serializer.fromJson<String?>(json['userCategoryId']),
      classLevel: serializer.fromJson<String>(json['classLevel']),
      confidence: serializer.fromJson<double?>(json['confidence']),
      modelId: serializer.fromJson<String?>(json['modelId']),
      promptVersion: serializer.fromJson<String?>(json['promptVersion']),
      alternativesJson: serializer.fromJson<String?>(json['alternativesJson']),
      status: serializer.fromJson<String>(json['status']),
      source: serializer.fromJson<String>(json['source']),
      fingerprint: serializer.fromJson<String>(json['fingerprint']),
      transferGroupId: serializer.fromJson<String?>(json['transferGroupId']),
      isInternalTransfer: serializer.fromJson<int>(json['isInternalTransfer']),
      isExcluded: serializer.fromJson<int>(json['isExcluded']),
      isBusiness: serializer.fromJson<int>(json['isBusiness']),
      note: serializer.fromJson<String?>(json['note']),
      balanceAfterMinor: serializer.fromJson<int?>(json['balanceAfterMinor']),
      rawMessageId: serializer.fromJson<String?>(json['rawMessageId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      version: serializer.fromJson<int>(json['version']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String?>(accountId),
      'occurredAt': serializer.toJson<int>(occurredAt),
      'capturedAt': serializer.toJson<int>(capturedAt),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'currency': serializer.toJson<String>(currency),
      'direction': serializer.toJson<String>(direction),
      'type': serializer.toJson<String>(type),
      'merchantText': serializer.toJson<String?>(merchantText),
      'merchantKey': serializer.toJson<String?>(merchantKey),
      'counterpartyName': serializer.toJson<String?>(counterpartyName),
      'referenceCode': serializer.toJson<String?>(referenceCode),
      'categoryId': serializer.toJson<String?>(categoryId),
      'userCategoryId': serializer.toJson<String?>(userCategoryId),
      'classLevel': serializer.toJson<String>(classLevel),
      'confidence': serializer.toJson<double?>(confidence),
      'modelId': serializer.toJson<String?>(modelId),
      'promptVersion': serializer.toJson<String?>(promptVersion),
      'alternativesJson': serializer.toJson<String?>(alternativesJson),
      'status': serializer.toJson<String>(status),
      'source': serializer.toJson<String>(source),
      'fingerprint': serializer.toJson<String>(fingerprint),
      'transferGroupId': serializer.toJson<String?>(transferGroupId),
      'isInternalTransfer': serializer.toJson<int>(isInternalTransfer),
      'isExcluded': serializer.toJson<int>(isExcluded),
      'isBusiness': serializer.toJson<int>(isBusiness),
      'note': serializer.toJson<String?>(note),
      'balanceAfterMinor': serializer.toJson<int?>(balanceAfterMinor),
      'rawMessageId': serializer.toJson<String?>(rawMessageId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'version': serializer.toJson<int>(version),
    };
  }

  Transaction copyWith({
    String? id,
    Value<String?> accountId = const Value.absent(),
    int? occurredAt,
    int? capturedAt,
    int? amountMinor,
    String? currency,
    String? direction,
    String? type,
    Value<String?> merchantText = const Value.absent(),
    Value<String?> merchantKey = const Value.absent(),
    Value<String?> counterpartyName = const Value.absent(),
    Value<String?> referenceCode = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
    Value<String?> userCategoryId = const Value.absent(),
    String? classLevel,
    Value<double?> confidence = const Value.absent(),
    Value<String?> modelId = const Value.absent(),
    Value<String?> promptVersion = const Value.absent(),
    Value<String?> alternativesJson = const Value.absent(),
    String? status,
    String? source,
    String? fingerprint,
    Value<String?> transferGroupId = const Value.absent(),
    int? isInternalTransfer,
    int? isExcluded,
    int? isBusiness,
    Value<String?> note = const Value.absent(),
    Value<int?> balanceAfterMinor = const Value.absent(),
    Value<String?> rawMessageId = const Value.absent(),
    int? createdAt,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    int? version,
  }) => Transaction(
    id: id ?? this.id,
    accountId: accountId.present ? accountId.value : this.accountId,
    occurredAt: occurredAt ?? this.occurredAt,
    capturedAt: capturedAt ?? this.capturedAt,
    amountMinor: amountMinor ?? this.amountMinor,
    currency: currency ?? this.currency,
    direction: direction ?? this.direction,
    type: type ?? this.type,
    merchantText: merchantText.present ? merchantText.value : this.merchantText,
    merchantKey: merchantKey.present ? merchantKey.value : this.merchantKey,
    counterpartyName: counterpartyName.present
        ? counterpartyName.value
        : this.counterpartyName,
    referenceCode: referenceCode.present
        ? referenceCode.value
        : this.referenceCode,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    userCategoryId: userCategoryId.present
        ? userCategoryId.value
        : this.userCategoryId,
    classLevel: classLevel ?? this.classLevel,
    confidence: confidence.present ? confidence.value : this.confidence,
    modelId: modelId.present ? modelId.value : this.modelId,
    promptVersion: promptVersion.present
        ? promptVersion.value
        : this.promptVersion,
    alternativesJson: alternativesJson.present
        ? alternativesJson.value
        : this.alternativesJson,
    status: status ?? this.status,
    source: source ?? this.source,
    fingerprint: fingerprint ?? this.fingerprint,
    transferGroupId: transferGroupId.present
        ? transferGroupId.value
        : this.transferGroupId,
    isInternalTransfer: isInternalTransfer ?? this.isInternalTransfer,
    isExcluded: isExcluded ?? this.isExcluded,
    isBusiness: isBusiness ?? this.isBusiness,
    note: note.present ? note.value : this.note,
    balanceAfterMinor: balanceAfterMinor.present
        ? balanceAfterMinor.value
        : this.balanceAfterMinor,
    rawMessageId: rawMessageId.present ? rawMessageId.value : this.rawMessageId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    version: version ?? this.version,
  );
  Transaction copyWithCompanion(TransactionsCompanion data) {
    return Transaction(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      capturedAt: data.capturedAt.present
          ? data.capturedAt.value
          : this.capturedAt,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
      currency: data.currency.present ? data.currency.value : this.currency,
      direction: data.direction.present ? data.direction.value : this.direction,
      type: data.type.present ? data.type.value : this.type,
      merchantText: data.merchantText.present
          ? data.merchantText.value
          : this.merchantText,
      merchantKey: data.merchantKey.present
          ? data.merchantKey.value
          : this.merchantKey,
      counterpartyName: data.counterpartyName.present
          ? data.counterpartyName.value
          : this.counterpartyName,
      referenceCode: data.referenceCode.present
          ? data.referenceCode.value
          : this.referenceCode,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      userCategoryId: data.userCategoryId.present
          ? data.userCategoryId.value
          : this.userCategoryId,
      classLevel: data.classLevel.present
          ? data.classLevel.value
          : this.classLevel,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      modelId: data.modelId.present ? data.modelId.value : this.modelId,
      promptVersion: data.promptVersion.present
          ? data.promptVersion.value
          : this.promptVersion,
      alternativesJson: data.alternativesJson.present
          ? data.alternativesJson.value
          : this.alternativesJson,
      status: data.status.present ? data.status.value : this.status,
      source: data.source.present ? data.source.value : this.source,
      fingerprint: data.fingerprint.present
          ? data.fingerprint.value
          : this.fingerprint,
      transferGroupId: data.transferGroupId.present
          ? data.transferGroupId.value
          : this.transferGroupId,
      isInternalTransfer: data.isInternalTransfer.present
          ? data.isInternalTransfer.value
          : this.isInternalTransfer,
      isExcluded: data.isExcluded.present
          ? data.isExcluded.value
          : this.isExcluded,
      isBusiness: data.isBusiness.present
          ? data.isBusiness.value
          : this.isBusiness,
      note: data.note.present ? data.note.value : this.note,
      balanceAfterMinor: data.balanceAfterMinor.present
          ? data.balanceAfterMinor.value
          : this.balanceAfterMinor,
      rawMessageId: data.rawMessageId.present
          ? data.rawMessageId.value
          : this.rawMessageId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      version: data.version.present ? data.version.value : this.version,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Transaction(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('currency: $currency, ')
          ..write('direction: $direction, ')
          ..write('type: $type, ')
          ..write('merchantText: $merchantText, ')
          ..write('merchantKey: $merchantKey, ')
          ..write('counterpartyName: $counterpartyName, ')
          ..write('referenceCode: $referenceCode, ')
          ..write('categoryId: $categoryId, ')
          ..write('userCategoryId: $userCategoryId, ')
          ..write('classLevel: $classLevel, ')
          ..write('confidence: $confidence, ')
          ..write('modelId: $modelId, ')
          ..write('promptVersion: $promptVersion, ')
          ..write('alternativesJson: $alternativesJson, ')
          ..write('status: $status, ')
          ..write('source: $source, ')
          ..write('fingerprint: $fingerprint, ')
          ..write('transferGroupId: $transferGroupId, ')
          ..write('isInternalTransfer: $isInternalTransfer, ')
          ..write('isExcluded: $isExcluded, ')
          ..write('isBusiness: $isBusiness, ')
          ..write('note: $note, ')
          ..write('balanceAfterMinor: $balanceAfterMinor, ')
          ..write('rawMessageId: $rawMessageId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('version: $version')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    accountId,
    occurredAt,
    capturedAt,
    amountMinor,
    currency,
    direction,
    type,
    merchantText,
    merchantKey,
    counterpartyName,
    referenceCode,
    categoryId,
    userCategoryId,
    classLevel,
    confidence,
    modelId,
    promptVersion,
    alternativesJson,
    status,
    source,
    fingerprint,
    transferGroupId,
    isInternalTransfer,
    isExcluded,
    isBusiness,
    note,
    balanceAfterMinor,
    rawMessageId,
    createdAt,
    updatedAt,
    deletedAt,
    version,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Transaction &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.occurredAt == this.occurredAt &&
          other.capturedAt == this.capturedAt &&
          other.amountMinor == this.amountMinor &&
          other.currency == this.currency &&
          other.direction == this.direction &&
          other.type == this.type &&
          other.merchantText == this.merchantText &&
          other.merchantKey == this.merchantKey &&
          other.counterpartyName == this.counterpartyName &&
          other.referenceCode == this.referenceCode &&
          other.categoryId == this.categoryId &&
          other.userCategoryId == this.userCategoryId &&
          other.classLevel == this.classLevel &&
          other.confidence == this.confidence &&
          other.modelId == this.modelId &&
          other.promptVersion == this.promptVersion &&
          other.alternativesJson == this.alternativesJson &&
          other.status == this.status &&
          other.source == this.source &&
          other.fingerprint == this.fingerprint &&
          other.transferGroupId == this.transferGroupId &&
          other.isInternalTransfer == this.isInternalTransfer &&
          other.isExcluded == this.isExcluded &&
          other.isBusiness == this.isBusiness &&
          other.note == this.note &&
          other.balanceAfterMinor == this.balanceAfterMinor &&
          other.rawMessageId == this.rawMessageId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.version == this.version);
}

class TransactionsCompanion extends UpdateCompanion<Transaction> {
  final Value<String> id;
  final Value<String?> accountId;
  final Value<int> occurredAt;
  final Value<int> capturedAt;
  final Value<int> amountMinor;
  final Value<String> currency;
  final Value<String> direction;
  final Value<String> type;
  final Value<String?> merchantText;
  final Value<String?> merchantKey;
  final Value<String?> counterpartyName;
  final Value<String?> referenceCode;
  final Value<String?> categoryId;
  final Value<String?> userCategoryId;
  final Value<String> classLevel;
  final Value<double?> confidence;
  final Value<String?> modelId;
  final Value<String?> promptVersion;
  final Value<String?> alternativesJson;
  final Value<String> status;
  final Value<String> source;
  final Value<String> fingerprint;
  final Value<String?> transferGroupId;
  final Value<int> isInternalTransfer;
  final Value<int> isExcluded;
  final Value<int> isBusiness;
  final Value<String?> note;
  final Value<int?> balanceAfterMinor;
  final Value<String?> rawMessageId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> version;
  final Value<int> rowid;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.currency = const Value.absent(),
    this.direction = const Value.absent(),
    this.type = const Value.absent(),
    this.merchantText = const Value.absent(),
    this.merchantKey = const Value.absent(),
    this.counterpartyName = const Value.absent(),
    this.referenceCode = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.userCategoryId = const Value.absent(),
    this.classLevel = const Value.absent(),
    this.confidence = const Value.absent(),
    this.modelId = const Value.absent(),
    this.promptVersion = const Value.absent(),
    this.alternativesJson = const Value.absent(),
    this.status = const Value.absent(),
    this.source = const Value.absent(),
    this.fingerprint = const Value.absent(),
    this.transferGroupId = const Value.absent(),
    this.isInternalTransfer = const Value.absent(),
    this.isExcluded = const Value.absent(),
    this.isBusiness = const Value.absent(),
    this.note = const Value.absent(),
    this.balanceAfterMinor = const Value.absent(),
    this.rawMessageId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionsCompanion.insert({
    required String id,
    this.accountId = const Value.absent(),
    required int occurredAt,
    required int capturedAt,
    required int amountMinor,
    this.currency = const Value.absent(),
    required String direction,
    required String type,
    this.merchantText = const Value.absent(),
    this.merchantKey = const Value.absent(),
    this.counterpartyName = const Value.absent(),
    this.referenceCode = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.userCategoryId = const Value.absent(),
    this.classLevel = const Value.absent(),
    this.confidence = const Value.absent(),
    this.modelId = const Value.absent(),
    this.promptVersion = const Value.absent(),
    this.alternativesJson = const Value.absent(),
    required String status,
    required String source,
    required String fingerprint,
    this.transferGroupId = const Value.absent(),
    this.isInternalTransfer = const Value.absent(),
    this.isExcluded = const Value.absent(),
    this.isBusiness = const Value.absent(),
    this.note = const Value.absent(),
    this.balanceAfterMinor = const Value.absent(),
    this.rawMessageId = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       occurredAt = Value(occurredAt),
       capturedAt = Value(capturedAt),
       amountMinor = Value(amountMinor),
       direction = Value(direction),
       type = Value(type),
       status = Value(status),
       source = Value(source),
       fingerprint = Value(fingerprint),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Transaction> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<int>? occurredAt,
    Expression<int>? capturedAt,
    Expression<int>? amountMinor,
    Expression<String>? currency,
    Expression<String>? direction,
    Expression<String>? type,
    Expression<String>? merchantText,
    Expression<String>? merchantKey,
    Expression<String>? counterpartyName,
    Expression<String>? referenceCode,
    Expression<String>? categoryId,
    Expression<String>? userCategoryId,
    Expression<String>? classLevel,
    Expression<double>? confidence,
    Expression<String>? modelId,
    Expression<String>? promptVersion,
    Expression<String>? alternativesJson,
    Expression<String>? status,
    Expression<String>? source,
    Expression<String>? fingerprint,
    Expression<String>? transferGroupId,
    Expression<int>? isInternalTransfer,
    Expression<int>? isExcluded,
    Expression<int>? isBusiness,
    Expression<String>? note,
    Expression<int>? balanceAfterMinor,
    Expression<String>? rawMessageId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? version,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (capturedAt != null) 'captured_at': capturedAt,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (currency != null) 'currency': currency,
      if (direction != null) 'direction': direction,
      if (type != null) 'type': type,
      if (merchantText != null) 'merchant_text': merchantText,
      if (merchantKey != null) 'merchant_key': merchantKey,
      if (counterpartyName != null) 'counterparty_name': counterpartyName,
      if (referenceCode != null) 'reference_code': referenceCode,
      if (categoryId != null) 'category_id': categoryId,
      if (userCategoryId != null) 'user_category_id': userCategoryId,
      if (classLevel != null) 'class_level': classLevel,
      if (confidence != null) 'confidence': confidence,
      if (modelId != null) 'model_id': modelId,
      if (promptVersion != null) 'prompt_version': promptVersion,
      if (alternativesJson != null) 'alternatives_json': alternativesJson,
      if (status != null) 'status': status,
      if (source != null) 'source': source,
      if (fingerprint != null) 'fingerprint': fingerprint,
      if (transferGroupId != null) 'transfer_group_id': transferGroupId,
      if (isInternalTransfer != null)
        'is_internal_transfer': isInternalTransfer,
      if (isExcluded != null) 'is_excluded': isExcluded,
      if (isBusiness != null) 'is_business': isBusiness,
      if (note != null) 'note': note,
      if (balanceAfterMinor != null) 'balance_after_minor': balanceAfterMinor,
      if (rawMessageId != null) 'raw_message_id': rawMessageId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (version != null) 'version': version,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionsCompanion copyWith({
    Value<String>? id,
    Value<String?>? accountId,
    Value<int>? occurredAt,
    Value<int>? capturedAt,
    Value<int>? amountMinor,
    Value<String>? currency,
    Value<String>? direction,
    Value<String>? type,
    Value<String?>? merchantText,
    Value<String?>? merchantKey,
    Value<String?>? counterpartyName,
    Value<String?>? referenceCode,
    Value<String?>? categoryId,
    Value<String?>? userCategoryId,
    Value<String>? classLevel,
    Value<double?>? confidence,
    Value<String?>? modelId,
    Value<String?>? promptVersion,
    Value<String?>? alternativesJson,
    Value<String>? status,
    Value<String>? source,
    Value<String>? fingerprint,
    Value<String?>? transferGroupId,
    Value<int>? isInternalTransfer,
    Value<int>? isExcluded,
    Value<int>? isBusiness,
    Value<String?>? note,
    Value<int?>? balanceAfterMinor,
    Value<String?>? rawMessageId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? version,
    Value<int>? rowid,
  }) {
    return TransactionsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      occurredAt: occurredAt ?? this.occurredAt,
      capturedAt: capturedAt ?? this.capturedAt,
      amountMinor: amountMinor ?? this.amountMinor,
      currency: currency ?? this.currency,
      direction: direction ?? this.direction,
      type: type ?? this.type,
      merchantText: merchantText ?? this.merchantText,
      merchantKey: merchantKey ?? this.merchantKey,
      counterpartyName: counterpartyName ?? this.counterpartyName,
      referenceCode: referenceCode ?? this.referenceCode,
      categoryId: categoryId ?? this.categoryId,
      userCategoryId: userCategoryId ?? this.userCategoryId,
      classLevel: classLevel ?? this.classLevel,
      confidence: confidence ?? this.confidence,
      modelId: modelId ?? this.modelId,
      promptVersion: promptVersion ?? this.promptVersion,
      alternativesJson: alternativesJson ?? this.alternativesJson,
      status: status ?? this.status,
      source: source ?? this.source,
      fingerprint: fingerprint ?? this.fingerprint,
      transferGroupId: transferGroupId ?? this.transferGroupId,
      isInternalTransfer: isInternalTransfer ?? this.isInternalTransfer,
      isExcluded: isExcluded ?? this.isExcluded,
      isBusiness: isBusiness ?? this.isBusiness,
      note: note ?? this.note,
      balanceAfterMinor: balanceAfterMinor ?? this.balanceAfterMinor,
      rawMessageId: rawMessageId ?? this.rawMessageId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      version: version ?? this.version,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<int>(occurredAt.value);
    }
    if (capturedAt.present) {
      map['captured_at'] = Variable<int>(capturedAt.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (merchantText.present) {
      map['merchant_text'] = Variable<String>(merchantText.value);
    }
    if (merchantKey.present) {
      map['merchant_key'] = Variable<String>(merchantKey.value);
    }
    if (counterpartyName.present) {
      map['counterparty_name'] = Variable<String>(counterpartyName.value);
    }
    if (referenceCode.present) {
      map['reference_code'] = Variable<String>(referenceCode.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (userCategoryId.present) {
      map['user_category_id'] = Variable<String>(userCategoryId.value);
    }
    if (classLevel.present) {
      map['class_level'] = Variable<String>(classLevel.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (modelId.present) {
      map['model_id'] = Variable<String>(modelId.value);
    }
    if (promptVersion.present) {
      map['prompt_version'] = Variable<String>(promptVersion.value);
    }
    if (alternativesJson.present) {
      map['alternatives_json'] = Variable<String>(alternativesJson.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (fingerprint.present) {
      map['fingerprint'] = Variable<String>(fingerprint.value);
    }
    if (transferGroupId.present) {
      map['transfer_group_id'] = Variable<String>(transferGroupId.value);
    }
    if (isInternalTransfer.present) {
      map['is_internal_transfer'] = Variable<int>(isInternalTransfer.value);
    }
    if (isExcluded.present) {
      map['is_excluded'] = Variable<int>(isExcluded.value);
    }
    if (isBusiness.present) {
      map['is_business'] = Variable<int>(isBusiness.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (balanceAfterMinor.present) {
      map['balance_after_minor'] = Variable<int>(balanceAfterMinor.value);
    }
    if (rawMessageId.present) {
      map['raw_message_id'] = Variable<String>(rawMessageId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('currency: $currency, ')
          ..write('direction: $direction, ')
          ..write('type: $type, ')
          ..write('merchantText: $merchantText, ')
          ..write('merchantKey: $merchantKey, ')
          ..write('counterpartyName: $counterpartyName, ')
          ..write('referenceCode: $referenceCode, ')
          ..write('categoryId: $categoryId, ')
          ..write('userCategoryId: $userCategoryId, ')
          ..write('classLevel: $classLevel, ')
          ..write('confidence: $confidence, ')
          ..write('modelId: $modelId, ')
          ..write('promptVersion: $promptVersion, ')
          ..write('alternativesJson: $alternativesJson, ')
          ..write('status: $status, ')
          ..write('source: $source, ')
          ..write('fingerprint: $fingerprint, ')
          ..write('transferGroupId: $transferGroupId, ')
          ..write('isInternalTransfer: $isInternalTransfer, ')
          ..write('isExcluded: $isExcluded, ')
          ..write('isBusiness: $isBusiness, ')
          ..write('note: $note, ')
          ..write('balanceAfterMinor: $balanceAfterMinor, ')
          ..write('rawMessageId: $rawMessageId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('version: $version, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionSplitsTable extends TransactionSplits
    with TableInfo<$TransactionSplitsTable, TransactionSplit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionSplitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES taxonomy_categories (id)',
    ),
  );
  static const VerificationMeta _userCategoryIdMeta = const VerificationMeta(
    'userCategoryId',
  );
  @override
  late final GeneratedColumn<String> userCategoryId = GeneratedColumn<String>(
    'user_category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES user_categories (id)',
    ),
  );
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isBusinessMeta = const VerificationMeta(
    'isBusiness',
  );
  @override
  late final GeneratedColumn<int> isBusiness = GeneratedColumn<int>(
    'is_business',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    transactionId,
    categoryId,
    userCategoryId,
    amountMinor,
    isBusiness,
    note,
    sortOrder,
    createdAt,
    updatedAt,
    version,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction_splits';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionSplit> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('user_category_id')) {
      context.handle(
        _userCategoryIdMeta,
        userCategoryId.isAcceptableOrUnknown(
          data['user_category_id']!,
          _userCategoryIdMeta,
        ),
      );
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('is_business')) {
      context.handle(
        _isBusinessMeta,
        isBusiness.isAcceptableOrUnknown(data['is_business']!, _isBusinessMeta),
      );
    } else if (isInserting) {
      context.missing(_isBusinessMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransactionSplit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionSplit(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      userCategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_category_id'],
      ),
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      isBusiness: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_business'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
    );
  }

  @override
  $TransactionSplitsTable createAlias(String alias) {
    return $TransactionSplitsTable(attachedDatabase, alias);
  }
}

class TransactionSplit extends DataClass
    implements Insertable<TransactionSplit> {
  final String id;
  final String transactionId;
  final String categoryId;
  final String? userCategoryId;
  final int amountMinor;
  final int isBusiness;
  final String? note;
  final int sortOrder;
  final int createdAt;
  final int updatedAt;
  final int version;
  const TransactionSplit({
    required this.id,
    required this.transactionId,
    required this.categoryId,
    this.userCategoryId,
    required this.amountMinor,
    required this.isBusiness,
    this.note,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
    required this.version,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['transaction_id'] = Variable<String>(transactionId);
    map['category_id'] = Variable<String>(categoryId);
    if (!nullToAbsent || userCategoryId != null) {
      map['user_category_id'] = Variable<String>(userCategoryId);
    }
    map['amount_minor'] = Variable<int>(amountMinor);
    map['is_business'] = Variable<int>(isBusiness);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    map['version'] = Variable<int>(version);
    return map;
  }

  TransactionSplitsCompanion toCompanion(bool nullToAbsent) {
    return TransactionSplitsCompanion(
      id: Value(id),
      transactionId: Value(transactionId),
      categoryId: Value(categoryId),
      userCategoryId: userCategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(userCategoryId),
      amountMinor: Value(amountMinor),
      isBusiness: Value(isBusiness),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      sortOrder: Value(sortOrder),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      version: Value(version),
    );
  }

  factory TransactionSplit.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionSplit(
      id: serializer.fromJson<String>(json['id']),
      transactionId: serializer.fromJson<String>(json['transactionId']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      userCategoryId: serializer.fromJson<String?>(json['userCategoryId']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      isBusiness: serializer.fromJson<int>(json['isBusiness']),
      note: serializer.fromJson<String?>(json['note']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      version: serializer.fromJson<int>(json['version']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'transactionId': serializer.toJson<String>(transactionId),
      'categoryId': serializer.toJson<String>(categoryId),
      'userCategoryId': serializer.toJson<String?>(userCategoryId),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'isBusiness': serializer.toJson<int>(isBusiness),
      'note': serializer.toJson<String?>(note),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'version': serializer.toJson<int>(version),
    };
  }

  TransactionSplit copyWith({
    String? id,
    String? transactionId,
    String? categoryId,
    Value<String?> userCategoryId = const Value.absent(),
    int? amountMinor,
    int? isBusiness,
    Value<String?> note = const Value.absent(),
    int? sortOrder,
    int? createdAt,
    int? updatedAt,
    int? version,
  }) => TransactionSplit(
    id: id ?? this.id,
    transactionId: transactionId ?? this.transactionId,
    categoryId: categoryId ?? this.categoryId,
    userCategoryId: userCategoryId.present
        ? userCategoryId.value
        : this.userCategoryId,
    amountMinor: amountMinor ?? this.amountMinor,
    isBusiness: isBusiness ?? this.isBusiness,
    note: note.present ? note.value : this.note,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    version: version ?? this.version,
  );
  TransactionSplit copyWithCompanion(TransactionSplitsCompanion data) {
    return TransactionSplit(
      id: data.id.present ? data.id.value : this.id,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      userCategoryId: data.userCategoryId.present
          ? data.userCategoryId.value
          : this.userCategoryId,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
      isBusiness: data.isBusiness.present
          ? data.isBusiness.value
          : this.isBusiness,
      note: data.note.present ? data.note.value : this.note,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      version: data.version.present ? data.version.value : this.version,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionSplit(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('categoryId: $categoryId, ')
          ..write('userCategoryId: $userCategoryId, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('isBusiness: $isBusiness, ')
          ..write('note: $note, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('version: $version')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    transactionId,
    categoryId,
    userCategoryId,
    amountMinor,
    isBusiness,
    note,
    sortOrder,
    createdAt,
    updatedAt,
    version,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionSplit &&
          other.id == this.id &&
          other.transactionId == this.transactionId &&
          other.categoryId == this.categoryId &&
          other.userCategoryId == this.userCategoryId &&
          other.amountMinor == this.amountMinor &&
          other.isBusiness == this.isBusiness &&
          other.note == this.note &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.version == this.version);
}

class TransactionSplitsCompanion extends UpdateCompanion<TransactionSplit> {
  final Value<String> id;
  final Value<String> transactionId;
  final Value<String> categoryId;
  final Value<String?> userCategoryId;
  final Value<int> amountMinor;
  final Value<int> isBusiness;
  final Value<String?> note;
  final Value<int> sortOrder;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> version;
  final Value<int> rowid;
  const TransactionSplitsCompanion({
    this.id = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.userCategoryId = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.isBusiness = const Value.absent(),
    this.note = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionSplitsCompanion.insert({
    required String id,
    required String transactionId,
    required String categoryId,
    this.userCategoryId = const Value.absent(),
    required int amountMinor,
    required int isBusiness,
    this.note = const Value.absent(),
    required int sortOrder,
    required int createdAt,
    required int updatedAt,
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       transactionId = Value(transactionId),
       categoryId = Value(categoryId),
       amountMinor = Value(amountMinor),
       isBusiness = Value(isBusiness),
       sortOrder = Value(sortOrder),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<TransactionSplit> custom({
    Expression<String>? id,
    Expression<String>? transactionId,
    Expression<String>? categoryId,
    Expression<String>? userCategoryId,
    Expression<int>? amountMinor,
    Expression<int>? isBusiness,
    Expression<String>? note,
    Expression<int>? sortOrder,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? version,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (transactionId != null) 'transaction_id': transactionId,
      if (categoryId != null) 'category_id': categoryId,
      if (userCategoryId != null) 'user_category_id': userCategoryId,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (isBusiness != null) 'is_business': isBusiness,
      if (note != null) 'note': note,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (version != null) 'version': version,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionSplitsCompanion copyWith({
    Value<String>? id,
    Value<String>? transactionId,
    Value<String>? categoryId,
    Value<String?>? userCategoryId,
    Value<int>? amountMinor,
    Value<int>? isBusiness,
    Value<String?>? note,
    Value<int>? sortOrder,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? version,
    Value<int>? rowid,
  }) {
    return TransactionSplitsCompanion(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      categoryId: categoryId ?? this.categoryId,
      userCategoryId: userCategoryId ?? this.userCategoryId,
      amountMinor: amountMinor ?? this.amountMinor,
      isBusiness: isBusiness ?? this.isBusiness,
      note: note ?? this.note,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      version: version ?? this.version,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (userCategoryId.present) {
      map['user_category_id'] = Variable<String>(userCategoryId.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (isBusiness.present) {
      map['is_business'] = Variable<int>(isBusiness.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionSplitsCompanion(')
          ..write('id: $id, ')
          ..write('transactionId: $transactionId, ')
          ..write('categoryId: $categoryId, ')
          ..write('userCategoryId: $userCategoryId, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('isBusiness: $isBusiness, ')
          ..write('note: $note, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('version: $version, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RulesTable extends Rules with TableInfo<$RulesTable, Rule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _merchantKeyMeta = const VerificationMeta(
    'merchantKey',
  );
  @override
  late final GeneratedColumn<String> merchantKey = GeneratedColumn<String>(
    'merchant_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES taxonomy_categories (id)',
    ),
  );
  static const VerificationMeta _userCategoryIdMeta = const VerificationMeta(
    'userCategoryId',
  );
  @override
  late final GeneratedColumn<String> userCategoryId = GeneratedColumn<String>(
    'user_category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES user_categories (id)',
    ),
  );
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(100),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<int> isActive = GeneratedColumn<int>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _hitCountMeta = const VerificationMeta(
    'hitCount',
  );
  @override
  late final GeneratedColumn<int> hitCount = GeneratedColumn<int>(
    'hit_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastHitAtMeta = const VerificationMeta(
    'lastHitAt',
  );
  @override
  late final GeneratedColumn<int> lastHitAt = GeneratedColumn<int>(
    'last_hit_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    merchantKey,
    categoryId,
    userCategoryId,
    origin,
    priority,
    isActive,
    hitCount,
    lastHitAt,
    createdAt,
    updatedAt,
    deletedAt,
    version,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<Rule> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('merchant_key')) {
      context.handle(
        _merchantKeyMeta,
        merchantKey.isAcceptableOrUnknown(
          data['merchant_key']!,
          _merchantKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_merchantKeyMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('user_category_id')) {
      context.handle(
        _userCategoryIdMeta,
        userCategoryId.isAcceptableOrUnknown(
          data['user_category_id']!,
          _userCategoryIdMeta,
        ),
      );
    }
    if (data.containsKey('origin')) {
      context.handle(
        _originMeta,
        origin.isAcceptableOrUnknown(data['origin']!, _originMeta),
      );
    } else if (isInserting) {
      context.missing(_originMeta);
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('hit_count')) {
      context.handle(
        _hitCountMeta,
        hitCount.isAcceptableOrUnknown(data['hit_count']!, _hitCountMeta),
      );
    }
    if (data.containsKey('last_hit_at')) {
      context.handle(
        _lastHitAtMeta,
        lastHitAt.isAcceptableOrUnknown(data['last_hit_at']!, _lastHitAtMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Rule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Rule(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      merchantKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant_key'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      userCategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_category_id'],
      ),
      origin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin'],
      )!,
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}priority'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_active'],
      )!,
      hitCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hit_count'],
      ),
      lastHitAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_hit_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
    );
  }

  @override
  $RulesTable createAlias(String alias) {
    return $RulesTable(attachedDatabase, alias);
  }
}

class Rule extends DataClass implements Insertable<Rule> {
  final String id;
  final String merchantKey;
  final String categoryId;
  final String? userCategoryId;
  final String origin;
  final int priority;
  final int isActive;
  final int? hitCount;
  final int? lastHitAt;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final int version;
  const Rule({
    required this.id,
    required this.merchantKey,
    required this.categoryId,
    this.userCategoryId,
    required this.origin,
    required this.priority,
    required this.isActive,
    this.hitCount,
    this.lastHitAt,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.version,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['merchant_key'] = Variable<String>(merchantKey);
    map['category_id'] = Variable<String>(categoryId);
    if (!nullToAbsent || userCategoryId != null) {
      map['user_category_id'] = Variable<String>(userCategoryId);
    }
    map['origin'] = Variable<String>(origin);
    map['priority'] = Variable<int>(priority);
    map['is_active'] = Variable<int>(isActive);
    if (!nullToAbsent || hitCount != null) {
      map['hit_count'] = Variable<int>(hitCount);
    }
    if (!nullToAbsent || lastHitAt != null) {
      map['last_hit_at'] = Variable<int>(lastHitAt);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['version'] = Variable<int>(version);
    return map;
  }

  RulesCompanion toCompanion(bool nullToAbsent) {
    return RulesCompanion(
      id: Value(id),
      merchantKey: Value(merchantKey),
      categoryId: Value(categoryId),
      userCategoryId: userCategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(userCategoryId),
      origin: Value(origin),
      priority: Value(priority),
      isActive: Value(isActive),
      hitCount: hitCount == null && nullToAbsent
          ? const Value.absent()
          : Value(hitCount),
      lastHitAt: lastHitAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastHitAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      version: Value(version),
    );
  }

  factory Rule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Rule(
      id: serializer.fromJson<String>(json['id']),
      merchantKey: serializer.fromJson<String>(json['merchantKey']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      userCategoryId: serializer.fromJson<String?>(json['userCategoryId']),
      origin: serializer.fromJson<String>(json['origin']),
      priority: serializer.fromJson<int>(json['priority']),
      isActive: serializer.fromJson<int>(json['isActive']),
      hitCount: serializer.fromJson<int?>(json['hitCount']),
      lastHitAt: serializer.fromJson<int?>(json['lastHitAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      version: serializer.fromJson<int>(json['version']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'merchantKey': serializer.toJson<String>(merchantKey),
      'categoryId': serializer.toJson<String>(categoryId),
      'userCategoryId': serializer.toJson<String?>(userCategoryId),
      'origin': serializer.toJson<String>(origin),
      'priority': serializer.toJson<int>(priority),
      'isActive': serializer.toJson<int>(isActive),
      'hitCount': serializer.toJson<int?>(hitCount),
      'lastHitAt': serializer.toJson<int?>(lastHitAt),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'version': serializer.toJson<int>(version),
    };
  }

  Rule copyWith({
    String? id,
    String? merchantKey,
    String? categoryId,
    Value<String?> userCategoryId = const Value.absent(),
    String? origin,
    int? priority,
    int? isActive,
    Value<int?> hitCount = const Value.absent(),
    Value<int?> lastHitAt = const Value.absent(),
    int? createdAt,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    int? version,
  }) => Rule(
    id: id ?? this.id,
    merchantKey: merchantKey ?? this.merchantKey,
    categoryId: categoryId ?? this.categoryId,
    userCategoryId: userCategoryId.present
        ? userCategoryId.value
        : this.userCategoryId,
    origin: origin ?? this.origin,
    priority: priority ?? this.priority,
    isActive: isActive ?? this.isActive,
    hitCount: hitCount.present ? hitCount.value : this.hitCount,
    lastHitAt: lastHitAt.present ? lastHitAt.value : this.lastHitAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    version: version ?? this.version,
  );
  Rule copyWithCompanion(RulesCompanion data) {
    return Rule(
      id: data.id.present ? data.id.value : this.id,
      merchantKey: data.merchantKey.present
          ? data.merchantKey.value
          : this.merchantKey,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      userCategoryId: data.userCategoryId.present
          ? data.userCategoryId.value
          : this.userCategoryId,
      origin: data.origin.present ? data.origin.value : this.origin,
      priority: data.priority.present ? data.priority.value : this.priority,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      hitCount: data.hitCount.present ? data.hitCount.value : this.hitCount,
      lastHitAt: data.lastHitAt.present ? data.lastHitAt.value : this.lastHitAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      version: data.version.present ? data.version.value : this.version,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Rule(')
          ..write('id: $id, ')
          ..write('merchantKey: $merchantKey, ')
          ..write('categoryId: $categoryId, ')
          ..write('userCategoryId: $userCategoryId, ')
          ..write('origin: $origin, ')
          ..write('priority: $priority, ')
          ..write('isActive: $isActive, ')
          ..write('hitCount: $hitCount, ')
          ..write('lastHitAt: $lastHitAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('version: $version')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    merchantKey,
    categoryId,
    userCategoryId,
    origin,
    priority,
    isActive,
    hitCount,
    lastHitAt,
    createdAt,
    updatedAt,
    deletedAt,
    version,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Rule &&
          other.id == this.id &&
          other.merchantKey == this.merchantKey &&
          other.categoryId == this.categoryId &&
          other.userCategoryId == this.userCategoryId &&
          other.origin == this.origin &&
          other.priority == this.priority &&
          other.isActive == this.isActive &&
          other.hitCount == this.hitCount &&
          other.lastHitAt == this.lastHitAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.version == this.version);
}

class RulesCompanion extends UpdateCompanion<Rule> {
  final Value<String> id;
  final Value<String> merchantKey;
  final Value<String> categoryId;
  final Value<String?> userCategoryId;
  final Value<String> origin;
  final Value<int> priority;
  final Value<int> isActive;
  final Value<int?> hitCount;
  final Value<int?> lastHitAt;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> version;
  final Value<int> rowid;
  const RulesCompanion({
    this.id = const Value.absent(),
    this.merchantKey = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.userCategoryId = const Value.absent(),
    this.origin = const Value.absent(),
    this.priority = const Value.absent(),
    this.isActive = const Value.absent(),
    this.hitCount = const Value.absent(),
    this.lastHitAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RulesCompanion.insert({
    required String id,
    required String merchantKey,
    required String categoryId,
    this.userCategoryId = const Value.absent(),
    required String origin,
    this.priority = const Value.absent(),
    this.isActive = const Value.absent(),
    this.hitCount = const Value.absent(),
    this.lastHitAt = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       merchantKey = Value(merchantKey),
       categoryId = Value(categoryId),
       origin = Value(origin),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Rule> custom({
    Expression<String>? id,
    Expression<String>? merchantKey,
    Expression<String>? categoryId,
    Expression<String>? userCategoryId,
    Expression<String>? origin,
    Expression<int>? priority,
    Expression<int>? isActive,
    Expression<int>? hitCount,
    Expression<int>? lastHitAt,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? version,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (merchantKey != null) 'merchant_key': merchantKey,
      if (categoryId != null) 'category_id': categoryId,
      if (userCategoryId != null) 'user_category_id': userCategoryId,
      if (origin != null) 'origin': origin,
      if (priority != null) 'priority': priority,
      if (isActive != null) 'is_active': isActive,
      if (hitCount != null) 'hit_count': hitCount,
      if (lastHitAt != null) 'last_hit_at': lastHitAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (version != null) 'version': version,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RulesCompanion copyWith({
    Value<String>? id,
    Value<String>? merchantKey,
    Value<String>? categoryId,
    Value<String?>? userCategoryId,
    Value<String>? origin,
    Value<int>? priority,
    Value<int>? isActive,
    Value<int?>? hitCount,
    Value<int?>? lastHitAt,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? version,
    Value<int>? rowid,
  }) {
    return RulesCompanion(
      id: id ?? this.id,
      merchantKey: merchantKey ?? this.merchantKey,
      categoryId: categoryId ?? this.categoryId,
      userCategoryId: userCategoryId ?? this.userCategoryId,
      origin: origin ?? this.origin,
      priority: priority ?? this.priority,
      isActive: isActive ?? this.isActive,
      hitCount: hitCount ?? this.hitCount,
      lastHitAt: lastHitAt ?? this.lastHitAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      version: version ?? this.version,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (merchantKey.present) {
      map['merchant_key'] = Variable<String>(merchantKey.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (userCategoryId.present) {
      map['user_category_id'] = Variable<String>(userCategoryId.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<int>(isActive.value);
    }
    if (hitCount.present) {
      map['hit_count'] = Variable<int>(hitCount.value);
    }
    if (lastHitAt.present) {
      map['last_hit_at'] = Variable<int>(lastHitAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RulesCompanion(')
          ..write('id: $id, ')
          ..write('merchantKey: $merchantKey, ')
          ..write('categoryId: $categoryId, ')
          ..write('userCategoryId: $userCategoryId, ')
          ..write('origin: $origin, ')
          ..write('priority: $priority, ')
          ..write('isActive: $isActive, ')
          ..write('hitCount: $hitCount, ')
          ..write('lastHitAt: $lastHitAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('version: $version, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MerchantDictionaryTable extends MerchantDictionary
    with TableInfo<$MerchantDictionaryTable, MerchantDictionaryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MerchantDictionaryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _merchantKeyMeta = const VerificationMeta(
    'merchantKey',
  );
  @override
  late final GeneratedColumn<String> merchantKey = GeneratedColumn<String>(
    'merchant_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameFaMeta = const VerificationMeta(
    'displayNameFa',
  );
  @override
  late final GeneratedColumn<String> displayNameFa = GeneratedColumn<String>(
    'display_name_fa',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES taxonomy_categories (id)',
    ),
  );
  static const VerificationMeta _dictionaryVersionMeta = const VerificationMeta(
    'dictionaryVersion',
  );
  @override
  late final GeneratedColumn<int> dictionaryVersion = GeneratedColumn<int>(
    'dictionary_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _aliasesJsonMeta = const VerificationMeta(
    'aliasesJson',
  );
  @override
  late final GeneratedColumn<String> aliasesJson = GeneratedColumn<String>(
    'aliases_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    merchantKey,
    displayNameFa,
    categoryId,
    dictionaryVersion,
    aliasesJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merchant_dictionary';
  @override
  VerificationContext validateIntegrity(
    Insertable<MerchantDictionaryData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('merchant_key')) {
      context.handle(
        _merchantKeyMeta,
        merchantKey.isAcceptableOrUnknown(
          data['merchant_key']!,
          _merchantKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_merchantKeyMeta);
    }
    if (data.containsKey('display_name_fa')) {
      context.handle(
        _displayNameFaMeta,
        displayNameFa.isAcceptableOrUnknown(
          data['display_name_fa']!,
          _displayNameFaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameFaMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('dictionary_version')) {
      context.handle(
        _dictionaryVersionMeta,
        dictionaryVersion.isAcceptableOrUnknown(
          data['dictionary_version']!,
          _dictionaryVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dictionaryVersionMeta);
    }
    if (data.containsKey('aliases_json')) {
      context.handle(
        _aliasesJsonMeta,
        aliasesJson.isAcceptableOrUnknown(
          data['aliases_json']!,
          _aliasesJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_aliasesJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {merchantKey};
  @override
  MerchantDictionaryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MerchantDictionaryData(
      merchantKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant_key'],
      )!,
      displayNameFa: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name_fa'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      dictionaryVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dictionary_version'],
      )!,
      aliasesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aliases_json'],
      )!,
    );
  }

  @override
  $MerchantDictionaryTable createAlias(String alias) {
    return $MerchantDictionaryTable(attachedDatabase, alias);
  }
}

class MerchantDictionaryData extends DataClass
    implements Insertable<MerchantDictionaryData> {
  final String merchantKey;
  final String displayNameFa;
  final String categoryId;
  final int dictionaryVersion;
  final String aliasesJson;
  const MerchantDictionaryData({
    required this.merchantKey,
    required this.displayNameFa,
    required this.categoryId,
    required this.dictionaryVersion,
    required this.aliasesJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['merchant_key'] = Variable<String>(merchantKey);
    map['display_name_fa'] = Variable<String>(displayNameFa);
    map['category_id'] = Variable<String>(categoryId);
    map['dictionary_version'] = Variable<int>(dictionaryVersion);
    map['aliases_json'] = Variable<String>(aliasesJson);
    return map;
  }

  MerchantDictionaryCompanion toCompanion(bool nullToAbsent) {
    return MerchantDictionaryCompanion(
      merchantKey: Value(merchantKey),
      displayNameFa: Value(displayNameFa),
      categoryId: Value(categoryId),
      dictionaryVersion: Value(dictionaryVersion),
      aliasesJson: Value(aliasesJson),
    );
  }

  factory MerchantDictionaryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MerchantDictionaryData(
      merchantKey: serializer.fromJson<String>(json['merchantKey']),
      displayNameFa: serializer.fromJson<String>(json['displayNameFa']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      dictionaryVersion: serializer.fromJson<int>(json['dictionaryVersion']),
      aliasesJson: serializer.fromJson<String>(json['aliasesJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'merchantKey': serializer.toJson<String>(merchantKey),
      'displayNameFa': serializer.toJson<String>(displayNameFa),
      'categoryId': serializer.toJson<String>(categoryId),
      'dictionaryVersion': serializer.toJson<int>(dictionaryVersion),
      'aliasesJson': serializer.toJson<String>(aliasesJson),
    };
  }

  MerchantDictionaryData copyWith({
    String? merchantKey,
    String? displayNameFa,
    String? categoryId,
    int? dictionaryVersion,
    String? aliasesJson,
  }) => MerchantDictionaryData(
    merchantKey: merchantKey ?? this.merchantKey,
    displayNameFa: displayNameFa ?? this.displayNameFa,
    categoryId: categoryId ?? this.categoryId,
    dictionaryVersion: dictionaryVersion ?? this.dictionaryVersion,
    aliasesJson: aliasesJson ?? this.aliasesJson,
  );
  MerchantDictionaryData copyWithCompanion(MerchantDictionaryCompanion data) {
    return MerchantDictionaryData(
      merchantKey: data.merchantKey.present
          ? data.merchantKey.value
          : this.merchantKey,
      displayNameFa: data.displayNameFa.present
          ? data.displayNameFa.value
          : this.displayNameFa,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      dictionaryVersion: data.dictionaryVersion.present
          ? data.dictionaryVersion.value
          : this.dictionaryVersion,
      aliasesJson: data.aliasesJson.present
          ? data.aliasesJson.value
          : this.aliasesJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MerchantDictionaryData(')
          ..write('merchantKey: $merchantKey, ')
          ..write('displayNameFa: $displayNameFa, ')
          ..write('categoryId: $categoryId, ')
          ..write('dictionaryVersion: $dictionaryVersion, ')
          ..write('aliasesJson: $aliasesJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    merchantKey,
    displayNameFa,
    categoryId,
    dictionaryVersion,
    aliasesJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MerchantDictionaryData &&
          other.merchantKey == this.merchantKey &&
          other.displayNameFa == this.displayNameFa &&
          other.categoryId == this.categoryId &&
          other.dictionaryVersion == this.dictionaryVersion &&
          other.aliasesJson == this.aliasesJson);
}

class MerchantDictionaryCompanion
    extends UpdateCompanion<MerchantDictionaryData> {
  final Value<String> merchantKey;
  final Value<String> displayNameFa;
  final Value<String> categoryId;
  final Value<int> dictionaryVersion;
  final Value<String> aliasesJson;
  final Value<int> rowid;
  const MerchantDictionaryCompanion({
    this.merchantKey = const Value.absent(),
    this.displayNameFa = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.dictionaryVersion = const Value.absent(),
    this.aliasesJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MerchantDictionaryCompanion.insert({
    required String merchantKey,
    required String displayNameFa,
    required String categoryId,
    required int dictionaryVersion,
    required String aliasesJson,
    this.rowid = const Value.absent(),
  }) : merchantKey = Value(merchantKey),
       displayNameFa = Value(displayNameFa),
       categoryId = Value(categoryId),
       dictionaryVersion = Value(dictionaryVersion),
       aliasesJson = Value(aliasesJson);
  static Insertable<MerchantDictionaryData> custom({
    Expression<String>? merchantKey,
    Expression<String>? displayNameFa,
    Expression<String>? categoryId,
    Expression<int>? dictionaryVersion,
    Expression<String>? aliasesJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (merchantKey != null) 'merchant_key': merchantKey,
      if (displayNameFa != null) 'display_name_fa': displayNameFa,
      if (categoryId != null) 'category_id': categoryId,
      if (dictionaryVersion != null) 'dictionary_version': dictionaryVersion,
      if (aliasesJson != null) 'aliases_json': aliasesJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MerchantDictionaryCompanion copyWith({
    Value<String>? merchantKey,
    Value<String>? displayNameFa,
    Value<String>? categoryId,
    Value<int>? dictionaryVersion,
    Value<String>? aliasesJson,
    Value<int>? rowid,
  }) {
    return MerchantDictionaryCompanion(
      merchantKey: merchantKey ?? this.merchantKey,
      displayNameFa: displayNameFa ?? this.displayNameFa,
      categoryId: categoryId ?? this.categoryId,
      dictionaryVersion: dictionaryVersion ?? this.dictionaryVersion,
      aliasesJson: aliasesJson ?? this.aliasesJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (merchantKey.present) {
      map['merchant_key'] = Variable<String>(merchantKey.value);
    }
    if (displayNameFa.present) {
      map['display_name_fa'] = Variable<String>(displayNameFa.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (dictionaryVersion.present) {
      map['dictionary_version'] = Variable<int>(dictionaryVersion.value);
    }
    if (aliasesJson.present) {
      map['aliases_json'] = Variable<String>(aliasesJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MerchantDictionaryCompanion(')
          ..write('merchantKey: $merchantKey, ')
          ..write('displayNameFa: $displayNameFa, ')
          ..write('categoryId: $categoryId, ')
          ..write('dictionaryVersion: $dictionaryVersion, ')
          ..write('aliasesJson: $aliasesJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingClassificationsTable extends PendingClassifications
    with TableInfo<$PendingClassificationsTable, PendingClassification> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingClassificationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _scrubbedMerchantTextMeta =
      const VerificationMeta('scrubbedMerchantText');
  @override
  late final GeneratedColumn<String> scrubbedMerchantText =
      GeneratedColumn<String>(
        'scrubbed_merchant_text',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _amountBucketMeta = const VerificationMeta(
    'amountBucket',
  );
  @override
  late final GeneratedColumn<int> amountBucket = GeneratedColumn<int>(
    'amount_bucket',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nextAttemptAtMeta = const VerificationMeta(
    'nextAttemptAt',
  );
  @override
  late final GeneratedColumn<int> nextAttemptAt = GeneratedColumn<int>(
    'next_attempt_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jobIdMeta = const VerificationMeta('jobId');
  @override
  late final GeneratedColumn<String> jobId = GeneratedColumn<String>(
    'job_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    transactionId,
    scrubbedMerchantText,
    amountBucket,
    attempts,
    nextAttemptAt,
    jobId,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_classifications';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingClassification> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('scrubbed_merchant_text')) {
      context.handle(
        _scrubbedMerchantTextMeta,
        scrubbedMerchantText.isAcceptableOrUnknown(
          data['scrubbed_merchant_text']!,
          _scrubbedMerchantTextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scrubbedMerchantTextMeta);
    }
    if (data.containsKey('amount_bucket')) {
      context.handle(
        _amountBucketMeta,
        amountBucket.isAcceptableOrUnknown(
          data['amount_bucket']!,
          _amountBucketMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountBucketMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    } else if (isInserting) {
      context.missing(_attemptsMeta);
    }
    if (data.containsKey('next_attempt_at')) {
      context.handle(
        _nextAttemptAtMeta,
        nextAttemptAt.isAcceptableOrUnknown(
          data['next_attempt_at']!,
          _nextAttemptAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nextAttemptAtMeta);
    }
    if (data.containsKey('job_id')) {
      context.handle(
        _jobIdMeta,
        jobId.isAcceptableOrUnknown(data['job_id']!, _jobIdMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {transactionId};
  @override
  PendingClassification map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingClassification(
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_id'],
      )!,
      scrubbedMerchantText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scrubbed_merchant_text'],
      )!,
      amountBucket: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_bucket'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      nextAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_attempt_at'],
      )!,
      jobId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}job_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PendingClassificationsTable createAlias(String alias) {
    return $PendingClassificationsTable(attachedDatabase, alias);
  }
}

class PendingClassification extends DataClass
    implements Insertable<PendingClassification> {
  final String transactionId;
  final String scrubbedMerchantText;
  final int amountBucket;
  final int attempts;
  final int nextAttemptAt;
  final String? jobId;
  final int createdAt;
  const PendingClassification({
    required this.transactionId,
    required this.scrubbedMerchantText,
    required this.amountBucket,
    required this.attempts,
    required this.nextAttemptAt,
    this.jobId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['transaction_id'] = Variable<String>(transactionId);
    map['scrubbed_merchant_text'] = Variable<String>(scrubbedMerchantText);
    map['amount_bucket'] = Variable<int>(amountBucket);
    map['attempts'] = Variable<int>(attempts);
    map['next_attempt_at'] = Variable<int>(nextAttemptAt);
    if (!nullToAbsent || jobId != null) {
      map['job_id'] = Variable<String>(jobId);
    }
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  PendingClassificationsCompanion toCompanion(bool nullToAbsent) {
    return PendingClassificationsCompanion(
      transactionId: Value(transactionId),
      scrubbedMerchantText: Value(scrubbedMerchantText),
      amountBucket: Value(amountBucket),
      attempts: Value(attempts),
      nextAttemptAt: Value(nextAttemptAt),
      jobId: jobId == null && nullToAbsent
          ? const Value.absent()
          : Value(jobId),
      createdAt: Value(createdAt),
    );
  }

  factory PendingClassification.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingClassification(
      transactionId: serializer.fromJson<String>(json['transactionId']),
      scrubbedMerchantText: serializer.fromJson<String>(
        json['scrubbedMerchantText'],
      ),
      amountBucket: serializer.fromJson<int>(json['amountBucket']),
      attempts: serializer.fromJson<int>(json['attempts']),
      nextAttemptAt: serializer.fromJson<int>(json['nextAttemptAt']),
      jobId: serializer.fromJson<String?>(json['jobId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'transactionId': serializer.toJson<String>(transactionId),
      'scrubbedMerchantText': serializer.toJson<String>(scrubbedMerchantText),
      'amountBucket': serializer.toJson<int>(amountBucket),
      'attempts': serializer.toJson<int>(attempts),
      'nextAttemptAt': serializer.toJson<int>(nextAttemptAt),
      'jobId': serializer.toJson<String?>(jobId),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  PendingClassification copyWith({
    String? transactionId,
    String? scrubbedMerchantText,
    int? amountBucket,
    int? attempts,
    int? nextAttemptAt,
    Value<String?> jobId = const Value.absent(),
    int? createdAt,
  }) => PendingClassification(
    transactionId: transactionId ?? this.transactionId,
    scrubbedMerchantText: scrubbedMerchantText ?? this.scrubbedMerchantText,
    amountBucket: amountBucket ?? this.amountBucket,
    attempts: attempts ?? this.attempts,
    nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
    jobId: jobId.present ? jobId.value : this.jobId,
    createdAt: createdAt ?? this.createdAt,
  );
  PendingClassification copyWithCompanion(
    PendingClassificationsCompanion data,
  ) {
    return PendingClassification(
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      scrubbedMerchantText: data.scrubbedMerchantText.present
          ? data.scrubbedMerchantText.value
          : this.scrubbedMerchantText,
      amountBucket: data.amountBucket.present
          ? data.amountBucket.value
          : this.amountBucket,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      nextAttemptAt: data.nextAttemptAt.present
          ? data.nextAttemptAt.value
          : this.nextAttemptAt,
      jobId: data.jobId.present ? data.jobId.value : this.jobId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingClassification(')
          ..write('transactionId: $transactionId, ')
          ..write('scrubbedMerchantText: $scrubbedMerchantText, ')
          ..write('amountBucket: $amountBucket, ')
          ..write('attempts: $attempts, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('jobId: $jobId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    transactionId,
    scrubbedMerchantText,
    amountBucket,
    attempts,
    nextAttemptAt,
    jobId,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingClassification &&
          other.transactionId == this.transactionId &&
          other.scrubbedMerchantText == this.scrubbedMerchantText &&
          other.amountBucket == this.amountBucket &&
          other.attempts == this.attempts &&
          other.nextAttemptAt == this.nextAttemptAt &&
          other.jobId == this.jobId &&
          other.createdAt == this.createdAt);
}

class PendingClassificationsCompanion
    extends UpdateCompanion<PendingClassification> {
  final Value<String> transactionId;
  final Value<String> scrubbedMerchantText;
  final Value<int> amountBucket;
  final Value<int> attempts;
  final Value<int> nextAttemptAt;
  final Value<String?> jobId;
  final Value<int> createdAt;
  final Value<int> rowid;
  const PendingClassificationsCompanion({
    this.transactionId = const Value.absent(),
    this.scrubbedMerchantText = const Value.absent(),
    this.amountBucket = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.jobId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingClassificationsCompanion.insert({
    required String transactionId,
    required String scrubbedMerchantText,
    required int amountBucket,
    required int attempts,
    required int nextAttemptAt,
    this.jobId = const Value.absent(),
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : transactionId = Value(transactionId),
       scrubbedMerchantText = Value(scrubbedMerchantText),
       amountBucket = Value(amountBucket),
       attempts = Value(attempts),
       nextAttemptAt = Value(nextAttemptAt),
       createdAt = Value(createdAt);
  static Insertable<PendingClassification> custom({
    Expression<String>? transactionId,
    Expression<String>? scrubbedMerchantText,
    Expression<int>? amountBucket,
    Expression<int>? attempts,
    Expression<int>? nextAttemptAt,
    Expression<String>? jobId,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (transactionId != null) 'transaction_id': transactionId,
      if (scrubbedMerchantText != null)
        'scrubbed_merchant_text': scrubbedMerchantText,
      if (amountBucket != null) 'amount_bucket': amountBucket,
      if (attempts != null) 'attempts': attempts,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
      if (jobId != null) 'job_id': jobId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingClassificationsCompanion copyWith({
    Value<String>? transactionId,
    Value<String>? scrubbedMerchantText,
    Value<int>? amountBucket,
    Value<int>? attempts,
    Value<int>? nextAttemptAt,
    Value<String?>? jobId,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return PendingClassificationsCompanion(
      transactionId: transactionId ?? this.transactionId,
      scrubbedMerchantText: scrubbedMerchantText ?? this.scrubbedMerchantText,
      amountBucket: amountBucket ?? this.amountBucket,
      attempts: attempts ?? this.attempts,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
      jobId: jobId ?? this.jobId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (scrubbedMerchantText.present) {
      map['scrubbed_merchant_text'] = Variable<String>(
        scrubbedMerchantText.value,
      );
    }
    if (amountBucket.present) {
      map['amount_bucket'] = Variable<int>(amountBucket.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (nextAttemptAt.present) {
      map['next_attempt_at'] = Variable<int>(nextAttemptAt.value);
    }
    if (jobId.present) {
      map['job_id'] = Variable<String>(jobId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingClassificationsCompanion(')
          ..write('transactionId: $transactionId, ')
          ..write('scrubbedMerchantText: $scrubbedMerchantText, ')
          ..write('amountBucket: $amountBucket, ')
          ..write('attempts: $attempts, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('jobId: $jobId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CryptoWalletsTable extends CryptoWallets
    with TableInfo<$CryptoWalletsTable, CryptoWallet> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CryptoWalletsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chainMeta = const VerificationMeta('chain');
  @override
  late final GeneratedColumn<String> chain = GeneratedColumn<String>(
    'chain',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _networkMeta = const VerificationMeta(
    'network',
  );
  @override
  late final GeneratedColumn<String> network = GeneratedColumn<String>(
    'network',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addressFormatMeta = const VerificationMeta(
    'addressFormat',
  );
  @override
  late final GeneratedColumn<String> addressFormat = GeneratedColumn<String>(
    'address_format',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastSyncedAtMeta = const VerificationMeta(
    'lastSyncedAt',
  );
  @override
  late final GeneratedColumn<int> lastSyncedAt = GeneratedColumn<int>(
    'last_synced_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    chain,
    network,
    address,
    addressFormat,
    label,
    lastSyncedAt,
    createdAt,
    updatedAt,
    deletedAt,
    version,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'crypto_wallets';
  @override
  VerificationContext validateIntegrity(
    Insertable<CryptoWallet> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('chain')) {
      context.handle(
        _chainMeta,
        chain.isAcceptableOrUnknown(data['chain']!, _chainMeta),
      );
    } else if (isInserting) {
      context.missing(_chainMeta);
    }
    if (data.containsKey('network')) {
      context.handle(
        _networkMeta,
        network.isAcceptableOrUnknown(data['network']!, _networkMeta),
      );
    } else if (isInserting) {
      context.missing(_networkMeta);
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    } else if (isInserting) {
      context.missing(_addressMeta);
    }
    if (data.containsKey('address_format')) {
      context.handle(
        _addressFormatMeta,
        addressFormat.isAcceptableOrUnknown(
          data['address_format']!,
          _addressFormatMeta,
        ),
      );
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('last_synced_at')) {
      context.handle(
        _lastSyncedAtMeta,
        lastSyncedAt.isAcceptableOrUnknown(
          data['last_synced_at']!,
          _lastSyncedAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CryptoWallet map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CryptoWallet(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      chain: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chain'],
      )!,
      network: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}network'],
      )!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      )!,
      addressFormat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address_format'],
      ),
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      lastSyncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_synced_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
    );
  }

  @override
  $CryptoWalletsTable createAlias(String alias) {
    return $CryptoWalletsTable(attachedDatabase, alias);
  }
}

class CryptoWallet extends DataClass implements Insertable<CryptoWallet> {
  final String id;
  final String chain;
  final String network;
  final String address;
  final String? addressFormat;
  final String label;
  final int? lastSyncedAt;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final int version;
  const CryptoWallet({
    required this.id,
    required this.chain,
    required this.network,
    required this.address,
    this.addressFormat,
    required this.label,
    this.lastSyncedAt,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.version,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['chain'] = Variable<String>(chain);
    map['network'] = Variable<String>(network);
    map['address'] = Variable<String>(address);
    if (!nullToAbsent || addressFormat != null) {
      map['address_format'] = Variable<String>(addressFormat);
    }
    map['label'] = Variable<String>(label);
    if (!nullToAbsent || lastSyncedAt != null) {
      map['last_synced_at'] = Variable<int>(lastSyncedAt);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['version'] = Variable<int>(version);
    return map;
  }

  CryptoWalletsCompanion toCompanion(bool nullToAbsent) {
    return CryptoWalletsCompanion(
      id: Value(id),
      chain: Value(chain),
      network: Value(network),
      address: Value(address),
      addressFormat: addressFormat == null && nullToAbsent
          ? const Value.absent()
          : Value(addressFormat),
      label: Value(label),
      lastSyncedAt: lastSyncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      version: Value(version),
    );
  }

  factory CryptoWallet.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CryptoWallet(
      id: serializer.fromJson<String>(json['id']),
      chain: serializer.fromJson<String>(json['chain']),
      network: serializer.fromJson<String>(json['network']),
      address: serializer.fromJson<String>(json['address']),
      addressFormat: serializer.fromJson<String?>(json['addressFormat']),
      label: serializer.fromJson<String>(json['label']),
      lastSyncedAt: serializer.fromJson<int?>(json['lastSyncedAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      version: serializer.fromJson<int>(json['version']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'chain': serializer.toJson<String>(chain),
      'network': serializer.toJson<String>(network),
      'address': serializer.toJson<String>(address),
      'addressFormat': serializer.toJson<String?>(addressFormat),
      'label': serializer.toJson<String>(label),
      'lastSyncedAt': serializer.toJson<int?>(lastSyncedAt),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'version': serializer.toJson<int>(version),
    };
  }

  CryptoWallet copyWith({
    String? id,
    String? chain,
    String? network,
    String? address,
    Value<String?> addressFormat = const Value.absent(),
    String? label,
    Value<int?> lastSyncedAt = const Value.absent(),
    int? createdAt,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    int? version,
  }) => CryptoWallet(
    id: id ?? this.id,
    chain: chain ?? this.chain,
    network: network ?? this.network,
    address: address ?? this.address,
    addressFormat: addressFormat.present
        ? addressFormat.value
        : this.addressFormat,
    label: label ?? this.label,
    lastSyncedAt: lastSyncedAt.present ? lastSyncedAt.value : this.lastSyncedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    version: version ?? this.version,
  );
  CryptoWallet copyWithCompanion(CryptoWalletsCompanion data) {
    return CryptoWallet(
      id: data.id.present ? data.id.value : this.id,
      chain: data.chain.present ? data.chain.value : this.chain,
      network: data.network.present ? data.network.value : this.network,
      address: data.address.present ? data.address.value : this.address,
      addressFormat: data.addressFormat.present
          ? data.addressFormat.value
          : this.addressFormat,
      label: data.label.present ? data.label.value : this.label,
      lastSyncedAt: data.lastSyncedAt.present
          ? data.lastSyncedAt.value
          : this.lastSyncedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      version: data.version.present ? data.version.value : this.version,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CryptoWallet(')
          ..write('id: $id, ')
          ..write('chain: $chain, ')
          ..write('network: $network, ')
          ..write('address: $address, ')
          ..write('addressFormat: $addressFormat, ')
          ..write('label: $label, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('version: $version')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    chain,
    network,
    address,
    addressFormat,
    label,
    lastSyncedAt,
    createdAt,
    updatedAt,
    deletedAt,
    version,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CryptoWallet &&
          other.id == this.id &&
          other.chain == this.chain &&
          other.network == this.network &&
          other.address == this.address &&
          other.addressFormat == this.addressFormat &&
          other.label == this.label &&
          other.lastSyncedAt == this.lastSyncedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.version == this.version);
}

class CryptoWalletsCompanion extends UpdateCompanion<CryptoWallet> {
  final Value<String> id;
  final Value<String> chain;
  final Value<String> network;
  final Value<String> address;
  final Value<String?> addressFormat;
  final Value<String> label;
  final Value<int?> lastSyncedAt;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> version;
  final Value<int> rowid;
  const CryptoWalletsCompanion({
    this.id = const Value.absent(),
    this.chain = const Value.absent(),
    this.network = const Value.absent(),
    this.address = const Value.absent(),
    this.addressFormat = const Value.absent(),
    this.label = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CryptoWalletsCompanion.insert({
    required String id,
    required String chain,
    required String network,
    required String address,
    this.addressFormat = const Value.absent(),
    required String label,
    this.lastSyncedAt = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       chain = Value(chain),
       network = Value(network),
       address = Value(address),
       label = Value(label),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CryptoWallet> custom({
    Expression<String>? id,
    Expression<String>? chain,
    Expression<String>? network,
    Expression<String>? address,
    Expression<String>? addressFormat,
    Expression<String>? label,
    Expression<int>? lastSyncedAt,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? version,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (chain != null) 'chain': chain,
      if (network != null) 'network': network,
      if (address != null) 'address': address,
      if (addressFormat != null) 'address_format': addressFormat,
      if (label != null) 'label': label,
      if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (version != null) 'version': version,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CryptoWalletsCompanion copyWith({
    Value<String>? id,
    Value<String>? chain,
    Value<String>? network,
    Value<String>? address,
    Value<String?>? addressFormat,
    Value<String>? label,
    Value<int?>? lastSyncedAt,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? version,
    Value<int>? rowid,
  }) {
    return CryptoWalletsCompanion(
      id: id ?? this.id,
      chain: chain ?? this.chain,
      network: network ?? this.network,
      address: address ?? this.address,
      addressFormat: addressFormat ?? this.addressFormat,
      label: label ?? this.label,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      version: version ?? this.version,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (chain.present) {
      map['chain'] = Variable<String>(chain.value);
    }
    if (network.present) {
      map['network'] = Variable<String>(network.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (addressFormat.present) {
      map['address_format'] = Variable<String>(addressFormat.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (lastSyncedAt.present) {
      map['last_synced_at'] = Variable<int>(lastSyncedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CryptoWalletsCompanion(')
          ..write('id: $id, ')
          ..write('chain: $chain, ')
          ..write('network: $network, ')
          ..write('address: $address, ')
          ..write('addressFormat: $addressFormat, ')
          ..write('label: $label, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('version: $version, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CryptoAssetsTable extends CryptoAssets
    with TableInfo<$CryptoAssetsTable, CryptoAsset> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CryptoAssetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _walletIdMeta = const VerificationMeta(
    'walletId',
  );
  @override
  late final GeneratedColumn<String> walletId = GeneratedColumn<String>(
    'wallet_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES crypto_wallets (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _symbolMeta = const VerificationMeta('symbol');
  @override
  late final GeneratedColumn<String> symbol = GeneratedColumn<String>(
    'symbol',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contractAddressMeta = const VerificationMeta(
    'contractAddress',
  );
  @override
  late final GeneratedColumn<String> contractAddress = GeneratedColumn<String>(
    'contract_address',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _balanceRawMeta = const VerificationMeta(
    'balanceRaw',
  );
  @override
  late final GeneratedColumn<String> balanceRaw = GeneratedColumn<String>(
    'balance_raw',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _decimalsMeta = const VerificationMeta(
    'decimals',
  );
  @override
  late final GeneratedColumn<int> decimals = GeneratedColumn<int>(
    'decimals',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _priceIrrMinorMeta = const VerificationMeta(
    'priceIrrMinor',
  );
  @override
  late final GeneratedColumn<int> priceIrrMinor = GeneratedColumn<int>(
    'price_irr_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _priceUsdCentsMeta = const VerificationMeta(
    'priceUsdCents',
  );
  @override
  late final GeneratedColumn<int> priceUsdCents = GeneratedColumn<int>(
    'price_usd_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _valueIrrMinorMeta = const VerificationMeta(
    'valueIrrMinor',
  );
  @override
  late final GeneratedColumn<int> valueIrrMinor = GeneratedColumn<int>(
    'value_irr_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _valueUsdCentsMeta = const VerificationMeta(
    'valueUsdCents',
  );
  @override
  late final GeneratedColumn<int> valueUsdCents = GeneratedColumn<int>(
    'value_usd_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _valueOverflowMeta = const VerificationMeta(
    'valueOverflow',
  );
  @override
  late final GeneratedColumn<int> valueOverflow = GeneratedColumn<int>(
    'value_overflow',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _change24hBpMeta = const VerificationMeta(
    'change24hBp',
  );
  @override
  late final GeneratedColumn<int> change24hBp = GeneratedColumn<int>(
    'change24h_bp',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isStaleMeta = const VerificationMeta(
    'isStale',
  );
  @override
  late final GeneratedColumn<int> isStale = GeneratedColumn<int>(
    'is_stale',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pricedAtMeta = const VerificationMeta(
    'pricedAt',
  );
  @override
  late final GeneratedColumn<int> pricedAt = GeneratedColumn<int>(
    'priced_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    walletId,
    symbol,
    contractAddress,
    balanceRaw,
    decimals,
    priceIrrMinor,
    priceUsdCents,
    valueIrrMinor,
    valueUsdCents,
    valueOverflow,
    change24hBp,
    isStale,
    pricedAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'crypto_assets';
  @override
  VerificationContext validateIntegrity(
    Insertable<CryptoAsset> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('wallet_id')) {
      context.handle(
        _walletIdMeta,
        walletId.isAcceptableOrUnknown(data['wallet_id']!, _walletIdMeta),
      );
    } else if (isInserting) {
      context.missing(_walletIdMeta);
    }
    if (data.containsKey('symbol')) {
      context.handle(
        _symbolMeta,
        symbol.isAcceptableOrUnknown(data['symbol']!, _symbolMeta),
      );
    } else if (isInserting) {
      context.missing(_symbolMeta);
    }
    if (data.containsKey('contract_address')) {
      context.handle(
        _contractAddressMeta,
        contractAddress.isAcceptableOrUnknown(
          data['contract_address']!,
          _contractAddressMeta,
        ),
      );
    }
    if (data.containsKey('balance_raw')) {
      context.handle(
        _balanceRawMeta,
        balanceRaw.isAcceptableOrUnknown(data['balance_raw']!, _balanceRawMeta),
      );
    } else if (isInserting) {
      context.missing(_balanceRawMeta);
    }
    if (data.containsKey('decimals')) {
      context.handle(
        _decimalsMeta,
        decimals.isAcceptableOrUnknown(data['decimals']!, _decimalsMeta),
      );
    } else if (isInserting) {
      context.missing(_decimalsMeta);
    }
    if (data.containsKey('price_irr_minor')) {
      context.handle(
        _priceIrrMinorMeta,
        priceIrrMinor.isAcceptableOrUnknown(
          data['price_irr_minor']!,
          _priceIrrMinorMeta,
        ),
      );
    }
    if (data.containsKey('price_usd_cents')) {
      context.handle(
        _priceUsdCentsMeta,
        priceUsdCents.isAcceptableOrUnknown(
          data['price_usd_cents']!,
          _priceUsdCentsMeta,
        ),
      );
    }
    if (data.containsKey('value_irr_minor')) {
      context.handle(
        _valueIrrMinorMeta,
        valueIrrMinor.isAcceptableOrUnknown(
          data['value_irr_minor']!,
          _valueIrrMinorMeta,
        ),
      );
    }
    if (data.containsKey('value_usd_cents')) {
      context.handle(
        _valueUsdCentsMeta,
        valueUsdCents.isAcceptableOrUnknown(
          data['value_usd_cents']!,
          _valueUsdCentsMeta,
        ),
      );
    }
    if (data.containsKey('value_overflow')) {
      context.handle(
        _valueOverflowMeta,
        valueOverflow.isAcceptableOrUnknown(
          data['value_overflow']!,
          _valueOverflowMeta,
        ),
      );
    }
    if (data.containsKey('change24h_bp')) {
      context.handle(
        _change24hBpMeta,
        change24hBp.isAcceptableOrUnknown(
          data['change24h_bp']!,
          _change24hBpMeta,
        ),
      );
    }
    if (data.containsKey('is_stale')) {
      context.handle(
        _isStaleMeta,
        isStale.isAcceptableOrUnknown(data['is_stale']!, _isStaleMeta),
      );
    } else if (isInserting) {
      context.missing(_isStaleMeta);
    }
    if (data.containsKey('priced_at')) {
      context.handle(
        _pricedAtMeta,
        pricedAt.isAcceptableOrUnknown(data['priced_at']!, _pricedAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CryptoAsset map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CryptoAsset(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      walletId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}wallet_id'],
      )!,
      symbol: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}symbol'],
      )!,
      contractAddress: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contract_address'],
      ),
      balanceRaw: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}balance_raw'],
      )!,
      decimals: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}decimals'],
      )!,
      priceIrrMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}price_irr_minor'],
      ),
      priceUsdCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}price_usd_cents'],
      ),
      valueIrrMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}value_irr_minor'],
      ),
      valueUsdCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}value_usd_cents'],
      ),
      valueOverflow: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}value_overflow'],
      )!,
      change24hBp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}change24h_bp'],
      ),
      isStale: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_stale'],
      )!,
      pricedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}priced_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CryptoAssetsTable createAlias(String alias) {
    return $CryptoAssetsTable(attachedDatabase, alias);
  }
}

class CryptoAsset extends DataClass implements Insertable<CryptoAsset> {
  final String id;
  final String walletId;
  final String symbol;
  final String? contractAddress;
  final String balanceRaw;
  final int decimals;
  final int? priceIrrMinor;
  final int? priceUsdCents;
  final int? valueIrrMinor;
  final int? valueUsdCents;
  final int valueOverflow;
  final int? change24hBp;
  final int isStale;
  final int? pricedAt;
  final int updatedAt;
  const CryptoAsset({
    required this.id,
    required this.walletId,
    required this.symbol,
    this.contractAddress,
    required this.balanceRaw,
    required this.decimals,
    this.priceIrrMinor,
    this.priceUsdCents,
    this.valueIrrMinor,
    this.valueUsdCents,
    required this.valueOverflow,
    this.change24hBp,
    required this.isStale,
    this.pricedAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['wallet_id'] = Variable<String>(walletId);
    map['symbol'] = Variable<String>(symbol);
    if (!nullToAbsent || contractAddress != null) {
      map['contract_address'] = Variable<String>(contractAddress);
    }
    map['balance_raw'] = Variable<String>(balanceRaw);
    map['decimals'] = Variable<int>(decimals);
    if (!nullToAbsent || priceIrrMinor != null) {
      map['price_irr_minor'] = Variable<int>(priceIrrMinor);
    }
    if (!nullToAbsent || priceUsdCents != null) {
      map['price_usd_cents'] = Variable<int>(priceUsdCents);
    }
    if (!nullToAbsent || valueIrrMinor != null) {
      map['value_irr_minor'] = Variable<int>(valueIrrMinor);
    }
    if (!nullToAbsent || valueUsdCents != null) {
      map['value_usd_cents'] = Variable<int>(valueUsdCents);
    }
    map['value_overflow'] = Variable<int>(valueOverflow);
    if (!nullToAbsent || change24hBp != null) {
      map['change24h_bp'] = Variable<int>(change24hBp);
    }
    map['is_stale'] = Variable<int>(isStale);
    if (!nullToAbsent || pricedAt != null) {
      map['priced_at'] = Variable<int>(pricedAt);
    }
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  CryptoAssetsCompanion toCompanion(bool nullToAbsent) {
    return CryptoAssetsCompanion(
      id: Value(id),
      walletId: Value(walletId),
      symbol: Value(symbol),
      contractAddress: contractAddress == null && nullToAbsent
          ? const Value.absent()
          : Value(contractAddress),
      balanceRaw: Value(balanceRaw),
      decimals: Value(decimals),
      priceIrrMinor: priceIrrMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(priceIrrMinor),
      priceUsdCents: priceUsdCents == null && nullToAbsent
          ? const Value.absent()
          : Value(priceUsdCents),
      valueIrrMinor: valueIrrMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(valueIrrMinor),
      valueUsdCents: valueUsdCents == null && nullToAbsent
          ? const Value.absent()
          : Value(valueUsdCents),
      valueOverflow: Value(valueOverflow),
      change24hBp: change24hBp == null && nullToAbsent
          ? const Value.absent()
          : Value(change24hBp),
      isStale: Value(isStale),
      pricedAt: pricedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(pricedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CryptoAsset.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CryptoAsset(
      id: serializer.fromJson<String>(json['id']),
      walletId: serializer.fromJson<String>(json['walletId']),
      symbol: serializer.fromJson<String>(json['symbol']),
      contractAddress: serializer.fromJson<String?>(json['contractAddress']),
      balanceRaw: serializer.fromJson<String>(json['balanceRaw']),
      decimals: serializer.fromJson<int>(json['decimals']),
      priceIrrMinor: serializer.fromJson<int?>(json['priceIrrMinor']),
      priceUsdCents: serializer.fromJson<int?>(json['priceUsdCents']),
      valueIrrMinor: serializer.fromJson<int?>(json['valueIrrMinor']),
      valueUsdCents: serializer.fromJson<int?>(json['valueUsdCents']),
      valueOverflow: serializer.fromJson<int>(json['valueOverflow']),
      change24hBp: serializer.fromJson<int?>(json['change24hBp']),
      isStale: serializer.fromJson<int>(json['isStale']),
      pricedAt: serializer.fromJson<int?>(json['pricedAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'walletId': serializer.toJson<String>(walletId),
      'symbol': serializer.toJson<String>(symbol),
      'contractAddress': serializer.toJson<String?>(contractAddress),
      'balanceRaw': serializer.toJson<String>(balanceRaw),
      'decimals': serializer.toJson<int>(decimals),
      'priceIrrMinor': serializer.toJson<int?>(priceIrrMinor),
      'priceUsdCents': serializer.toJson<int?>(priceUsdCents),
      'valueIrrMinor': serializer.toJson<int?>(valueIrrMinor),
      'valueUsdCents': serializer.toJson<int?>(valueUsdCents),
      'valueOverflow': serializer.toJson<int>(valueOverflow),
      'change24hBp': serializer.toJson<int?>(change24hBp),
      'isStale': serializer.toJson<int>(isStale),
      'pricedAt': serializer.toJson<int?>(pricedAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  CryptoAsset copyWith({
    String? id,
    String? walletId,
    String? symbol,
    Value<String?> contractAddress = const Value.absent(),
    String? balanceRaw,
    int? decimals,
    Value<int?> priceIrrMinor = const Value.absent(),
    Value<int?> priceUsdCents = const Value.absent(),
    Value<int?> valueIrrMinor = const Value.absent(),
    Value<int?> valueUsdCents = const Value.absent(),
    int? valueOverflow,
    Value<int?> change24hBp = const Value.absent(),
    int? isStale,
    Value<int?> pricedAt = const Value.absent(),
    int? updatedAt,
  }) => CryptoAsset(
    id: id ?? this.id,
    walletId: walletId ?? this.walletId,
    symbol: symbol ?? this.symbol,
    contractAddress: contractAddress.present
        ? contractAddress.value
        : this.contractAddress,
    balanceRaw: balanceRaw ?? this.balanceRaw,
    decimals: decimals ?? this.decimals,
    priceIrrMinor: priceIrrMinor.present
        ? priceIrrMinor.value
        : this.priceIrrMinor,
    priceUsdCents: priceUsdCents.present
        ? priceUsdCents.value
        : this.priceUsdCents,
    valueIrrMinor: valueIrrMinor.present
        ? valueIrrMinor.value
        : this.valueIrrMinor,
    valueUsdCents: valueUsdCents.present
        ? valueUsdCents.value
        : this.valueUsdCents,
    valueOverflow: valueOverflow ?? this.valueOverflow,
    change24hBp: change24hBp.present ? change24hBp.value : this.change24hBp,
    isStale: isStale ?? this.isStale,
    pricedAt: pricedAt.present ? pricedAt.value : this.pricedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CryptoAsset copyWithCompanion(CryptoAssetsCompanion data) {
    return CryptoAsset(
      id: data.id.present ? data.id.value : this.id,
      walletId: data.walletId.present ? data.walletId.value : this.walletId,
      symbol: data.symbol.present ? data.symbol.value : this.symbol,
      contractAddress: data.contractAddress.present
          ? data.contractAddress.value
          : this.contractAddress,
      balanceRaw: data.balanceRaw.present
          ? data.balanceRaw.value
          : this.balanceRaw,
      decimals: data.decimals.present ? data.decimals.value : this.decimals,
      priceIrrMinor: data.priceIrrMinor.present
          ? data.priceIrrMinor.value
          : this.priceIrrMinor,
      priceUsdCents: data.priceUsdCents.present
          ? data.priceUsdCents.value
          : this.priceUsdCents,
      valueIrrMinor: data.valueIrrMinor.present
          ? data.valueIrrMinor.value
          : this.valueIrrMinor,
      valueUsdCents: data.valueUsdCents.present
          ? data.valueUsdCents.value
          : this.valueUsdCents,
      valueOverflow: data.valueOverflow.present
          ? data.valueOverflow.value
          : this.valueOverflow,
      change24hBp: data.change24hBp.present
          ? data.change24hBp.value
          : this.change24hBp,
      isStale: data.isStale.present ? data.isStale.value : this.isStale,
      pricedAt: data.pricedAt.present ? data.pricedAt.value : this.pricedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CryptoAsset(')
          ..write('id: $id, ')
          ..write('walletId: $walletId, ')
          ..write('symbol: $symbol, ')
          ..write('contractAddress: $contractAddress, ')
          ..write('balanceRaw: $balanceRaw, ')
          ..write('decimals: $decimals, ')
          ..write('priceIrrMinor: $priceIrrMinor, ')
          ..write('priceUsdCents: $priceUsdCents, ')
          ..write('valueIrrMinor: $valueIrrMinor, ')
          ..write('valueUsdCents: $valueUsdCents, ')
          ..write('valueOverflow: $valueOverflow, ')
          ..write('change24hBp: $change24hBp, ')
          ..write('isStale: $isStale, ')
          ..write('pricedAt: $pricedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    walletId,
    symbol,
    contractAddress,
    balanceRaw,
    decimals,
    priceIrrMinor,
    priceUsdCents,
    valueIrrMinor,
    valueUsdCents,
    valueOverflow,
    change24hBp,
    isStale,
    pricedAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CryptoAsset &&
          other.id == this.id &&
          other.walletId == this.walletId &&
          other.symbol == this.symbol &&
          other.contractAddress == this.contractAddress &&
          other.balanceRaw == this.balanceRaw &&
          other.decimals == this.decimals &&
          other.priceIrrMinor == this.priceIrrMinor &&
          other.priceUsdCents == this.priceUsdCents &&
          other.valueIrrMinor == this.valueIrrMinor &&
          other.valueUsdCents == this.valueUsdCents &&
          other.valueOverflow == this.valueOverflow &&
          other.change24hBp == this.change24hBp &&
          other.isStale == this.isStale &&
          other.pricedAt == this.pricedAt &&
          other.updatedAt == this.updatedAt);
}

class CryptoAssetsCompanion extends UpdateCompanion<CryptoAsset> {
  final Value<String> id;
  final Value<String> walletId;
  final Value<String> symbol;
  final Value<String?> contractAddress;
  final Value<String> balanceRaw;
  final Value<int> decimals;
  final Value<int?> priceIrrMinor;
  final Value<int?> priceUsdCents;
  final Value<int?> valueIrrMinor;
  final Value<int?> valueUsdCents;
  final Value<int> valueOverflow;
  final Value<int?> change24hBp;
  final Value<int> isStale;
  final Value<int?> pricedAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const CryptoAssetsCompanion({
    this.id = const Value.absent(),
    this.walletId = const Value.absent(),
    this.symbol = const Value.absent(),
    this.contractAddress = const Value.absent(),
    this.balanceRaw = const Value.absent(),
    this.decimals = const Value.absent(),
    this.priceIrrMinor = const Value.absent(),
    this.priceUsdCents = const Value.absent(),
    this.valueIrrMinor = const Value.absent(),
    this.valueUsdCents = const Value.absent(),
    this.valueOverflow = const Value.absent(),
    this.change24hBp = const Value.absent(),
    this.isStale = const Value.absent(),
    this.pricedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CryptoAssetsCompanion.insert({
    required String id,
    required String walletId,
    required String symbol,
    this.contractAddress = const Value.absent(),
    required String balanceRaw,
    required int decimals,
    this.priceIrrMinor = const Value.absent(),
    this.priceUsdCents = const Value.absent(),
    this.valueIrrMinor = const Value.absent(),
    this.valueUsdCents = const Value.absent(),
    this.valueOverflow = const Value.absent(),
    this.change24hBp = const Value.absent(),
    required int isStale,
    this.pricedAt = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       walletId = Value(walletId),
       symbol = Value(symbol),
       balanceRaw = Value(balanceRaw),
       decimals = Value(decimals),
       isStale = Value(isStale),
       updatedAt = Value(updatedAt);
  static Insertable<CryptoAsset> custom({
    Expression<String>? id,
    Expression<String>? walletId,
    Expression<String>? symbol,
    Expression<String>? contractAddress,
    Expression<String>? balanceRaw,
    Expression<int>? decimals,
    Expression<int>? priceIrrMinor,
    Expression<int>? priceUsdCents,
    Expression<int>? valueIrrMinor,
    Expression<int>? valueUsdCents,
    Expression<int>? valueOverflow,
    Expression<int>? change24hBp,
    Expression<int>? isStale,
    Expression<int>? pricedAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (walletId != null) 'wallet_id': walletId,
      if (symbol != null) 'symbol': symbol,
      if (contractAddress != null) 'contract_address': contractAddress,
      if (balanceRaw != null) 'balance_raw': balanceRaw,
      if (decimals != null) 'decimals': decimals,
      if (priceIrrMinor != null) 'price_irr_minor': priceIrrMinor,
      if (priceUsdCents != null) 'price_usd_cents': priceUsdCents,
      if (valueIrrMinor != null) 'value_irr_minor': valueIrrMinor,
      if (valueUsdCents != null) 'value_usd_cents': valueUsdCents,
      if (valueOverflow != null) 'value_overflow': valueOverflow,
      if (change24hBp != null) 'change24h_bp': change24hBp,
      if (isStale != null) 'is_stale': isStale,
      if (pricedAt != null) 'priced_at': pricedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CryptoAssetsCompanion copyWith({
    Value<String>? id,
    Value<String>? walletId,
    Value<String>? symbol,
    Value<String?>? contractAddress,
    Value<String>? balanceRaw,
    Value<int>? decimals,
    Value<int?>? priceIrrMinor,
    Value<int?>? priceUsdCents,
    Value<int?>? valueIrrMinor,
    Value<int?>? valueUsdCents,
    Value<int>? valueOverflow,
    Value<int?>? change24hBp,
    Value<int>? isStale,
    Value<int?>? pricedAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return CryptoAssetsCompanion(
      id: id ?? this.id,
      walletId: walletId ?? this.walletId,
      symbol: symbol ?? this.symbol,
      contractAddress: contractAddress ?? this.contractAddress,
      balanceRaw: balanceRaw ?? this.balanceRaw,
      decimals: decimals ?? this.decimals,
      priceIrrMinor: priceIrrMinor ?? this.priceIrrMinor,
      priceUsdCents: priceUsdCents ?? this.priceUsdCents,
      valueIrrMinor: valueIrrMinor ?? this.valueIrrMinor,
      valueUsdCents: valueUsdCents ?? this.valueUsdCents,
      valueOverflow: valueOverflow ?? this.valueOverflow,
      change24hBp: change24hBp ?? this.change24hBp,
      isStale: isStale ?? this.isStale,
      pricedAt: pricedAt ?? this.pricedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (walletId.present) {
      map['wallet_id'] = Variable<String>(walletId.value);
    }
    if (symbol.present) {
      map['symbol'] = Variable<String>(symbol.value);
    }
    if (contractAddress.present) {
      map['contract_address'] = Variable<String>(contractAddress.value);
    }
    if (balanceRaw.present) {
      map['balance_raw'] = Variable<String>(balanceRaw.value);
    }
    if (decimals.present) {
      map['decimals'] = Variable<int>(decimals.value);
    }
    if (priceIrrMinor.present) {
      map['price_irr_minor'] = Variable<int>(priceIrrMinor.value);
    }
    if (priceUsdCents.present) {
      map['price_usd_cents'] = Variable<int>(priceUsdCents.value);
    }
    if (valueIrrMinor.present) {
      map['value_irr_minor'] = Variable<int>(valueIrrMinor.value);
    }
    if (valueUsdCents.present) {
      map['value_usd_cents'] = Variable<int>(valueUsdCents.value);
    }
    if (valueOverflow.present) {
      map['value_overflow'] = Variable<int>(valueOverflow.value);
    }
    if (change24hBp.present) {
      map['change24h_bp'] = Variable<int>(change24hBp.value);
    }
    if (isStale.present) {
      map['is_stale'] = Variable<int>(isStale.value);
    }
    if (pricedAt.present) {
      map['priced_at'] = Variable<int>(pricedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CryptoAssetsCompanion(')
          ..write('id: $id, ')
          ..write('walletId: $walletId, ')
          ..write('symbol: $symbol, ')
          ..write('contractAddress: $contractAddress, ')
          ..write('balanceRaw: $balanceRaw, ')
          ..write('decimals: $decimals, ')
          ..write('priceIrrMinor: $priceIrrMinor, ')
          ..write('priceUsdCents: $priceUsdCents, ')
          ..write('valueIrrMinor: $valueIrrMinor, ')
          ..write('valueUsdCents: $valueUsdCents, ')
          ..write('valueOverflow: $valueOverflow, ')
          ..write('change24hBp: $change24hBp, ')
          ..write('isStale: $isStale, ')
          ..write('pricedAt: $pricedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NotificationsTable extends Notifications
    with TableInfo<$NotificationsTable, Notification> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paramsJsonMeta = const VerificationMeta(
    'paramsJson',
  );
  @override
  late final GeneratedColumn<String> paramsJson = GeneratedColumn<String>(
    'params_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetRouteMeta = const VerificationMeta(
    'targetRoute',
  );
  @override
  late final GeneratedColumn<String> targetRoute = GeneratedColumn<String>(
    'target_route',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _readAtMeta = const VerificationMeta('readAt');
  @override
  late final GeneratedColumn<int> readAt = GeneratedColumn<int>(
    'read_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dismissedAtMeta = const VerificationMeta(
    'dismissedAt',
  );
  @override
  late final GeneratedColumn<int> dismissedAt = GeneratedColumn<int>(
    'dismissed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    paramsJson,
    targetRoute,
    createdAt,
    readAt,
    dismissedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notifications';
  @override
  VerificationContext validateIntegrity(
    Insertable<Notification> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('params_json')) {
      context.handle(
        _paramsJsonMeta,
        paramsJson.isAcceptableOrUnknown(data['params_json']!, _paramsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_paramsJsonMeta);
    }
    if (data.containsKey('target_route')) {
      context.handle(
        _targetRouteMeta,
        targetRoute.isAcceptableOrUnknown(
          data['target_route']!,
          _targetRouteMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetRouteMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('read_at')) {
      context.handle(
        _readAtMeta,
        readAt.isAcceptableOrUnknown(data['read_at']!, _readAtMeta),
      );
    }
    if (data.containsKey('dismissed_at')) {
      context.handle(
        _dismissedAtMeta,
        dismissedAt.isAcceptableOrUnknown(
          data['dismissed_at']!,
          _dismissedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Notification map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Notification(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      paramsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}params_json'],
      )!,
      targetRoute: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_route'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      readAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}read_at'],
      ),
      dismissedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dismissed_at'],
      ),
    );
  }

  @override
  $NotificationsTable createAlias(String alias) {
    return $NotificationsTable(attachedDatabase, alias);
  }
}

class Notification extends DataClass implements Insertable<Notification> {
  final String id;
  final String kind;
  final String paramsJson;
  final String targetRoute;
  final int createdAt;
  final int? readAt;
  final int? dismissedAt;
  const Notification({
    required this.id,
    required this.kind,
    required this.paramsJson,
    required this.targetRoute,
    required this.createdAt,
    this.readAt,
    this.dismissedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['kind'] = Variable<String>(kind);
    map['params_json'] = Variable<String>(paramsJson);
    map['target_route'] = Variable<String>(targetRoute);
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || readAt != null) {
      map['read_at'] = Variable<int>(readAt);
    }
    if (!nullToAbsent || dismissedAt != null) {
      map['dismissed_at'] = Variable<int>(dismissedAt);
    }
    return map;
  }

  NotificationsCompanion toCompanion(bool nullToAbsent) {
    return NotificationsCompanion(
      id: Value(id),
      kind: Value(kind),
      paramsJson: Value(paramsJson),
      targetRoute: Value(targetRoute),
      createdAt: Value(createdAt),
      readAt: readAt == null && nullToAbsent
          ? const Value.absent()
          : Value(readAt),
      dismissedAt: dismissedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(dismissedAt),
    );
  }

  factory Notification.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Notification(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      paramsJson: serializer.fromJson<String>(json['paramsJson']),
      targetRoute: serializer.fromJson<String>(json['targetRoute']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      readAt: serializer.fromJson<int?>(json['readAt']),
      dismissedAt: serializer.fromJson<int?>(json['dismissedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<String>(kind),
      'paramsJson': serializer.toJson<String>(paramsJson),
      'targetRoute': serializer.toJson<String>(targetRoute),
      'createdAt': serializer.toJson<int>(createdAt),
      'readAt': serializer.toJson<int?>(readAt),
      'dismissedAt': serializer.toJson<int?>(dismissedAt),
    };
  }

  Notification copyWith({
    String? id,
    String? kind,
    String? paramsJson,
    String? targetRoute,
    int? createdAt,
    Value<int?> readAt = const Value.absent(),
    Value<int?> dismissedAt = const Value.absent(),
  }) => Notification(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    paramsJson: paramsJson ?? this.paramsJson,
    targetRoute: targetRoute ?? this.targetRoute,
    createdAt: createdAt ?? this.createdAt,
    readAt: readAt.present ? readAt.value : this.readAt,
    dismissedAt: dismissedAt.present ? dismissedAt.value : this.dismissedAt,
  );
  Notification copyWithCompanion(NotificationsCompanion data) {
    return Notification(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      paramsJson: data.paramsJson.present
          ? data.paramsJson.value
          : this.paramsJson,
      targetRoute: data.targetRoute.present
          ? data.targetRoute.value
          : this.targetRoute,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      readAt: data.readAt.present ? data.readAt.value : this.readAt,
      dismissedAt: data.dismissedAt.present
          ? data.dismissedAt.value
          : this.dismissedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Notification(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('paramsJson: $paramsJson, ')
          ..write('targetRoute: $targetRoute, ')
          ..write('createdAt: $createdAt, ')
          ..write('readAt: $readAt, ')
          ..write('dismissedAt: $dismissedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    paramsJson,
    targetRoute,
    createdAt,
    readAt,
    dismissedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Notification &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.paramsJson == this.paramsJson &&
          other.targetRoute == this.targetRoute &&
          other.createdAt == this.createdAt &&
          other.readAt == this.readAt &&
          other.dismissedAt == this.dismissedAt);
}

class NotificationsCompanion extends UpdateCompanion<Notification> {
  final Value<String> id;
  final Value<String> kind;
  final Value<String> paramsJson;
  final Value<String> targetRoute;
  final Value<int> createdAt;
  final Value<int?> readAt;
  final Value<int?> dismissedAt;
  final Value<int> rowid;
  const NotificationsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.paramsJson = const Value.absent(),
    this.targetRoute = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.readAt = const Value.absent(),
    this.dismissedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NotificationsCompanion.insert({
    required String id,
    required String kind,
    required String paramsJson,
    required String targetRoute,
    required int createdAt,
    this.readAt = const Value.absent(),
    this.dismissedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       kind = Value(kind),
       paramsJson = Value(paramsJson),
       targetRoute = Value(targetRoute),
       createdAt = Value(createdAt);
  static Insertable<Notification> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<String>? paramsJson,
    Expression<String>? targetRoute,
    Expression<int>? createdAt,
    Expression<int>? readAt,
    Expression<int>? dismissedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (paramsJson != null) 'params_json': paramsJson,
      if (targetRoute != null) 'target_route': targetRoute,
      if (createdAt != null) 'created_at': createdAt,
      if (readAt != null) 'read_at': readAt,
      if (dismissedAt != null) 'dismissed_at': dismissedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NotificationsCompanion copyWith({
    Value<String>? id,
    Value<String>? kind,
    Value<String>? paramsJson,
    Value<String>? targetRoute,
    Value<int>? createdAt,
    Value<int?>? readAt,
    Value<int?>? dismissedAt,
    Value<int>? rowid,
  }) {
    return NotificationsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      paramsJson: paramsJson ?? this.paramsJson,
      targetRoute: targetRoute ?? this.targetRoute,
      createdAt: createdAt ?? this.createdAt,
      readAt: readAt ?? this.readAt,
      dismissedAt: dismissedAt ?? this.dismissedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (paramsJson.present) {
      map['params_json'] = Variable<String>(paramsJson.value);
    }
    if (targetRoute.present) {
      map['target_route'] = Variable<String>(targetRoute.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (readAt.present) {
      map['read_at'] = Variable<int>(readAt.value);
    }
    if (dismissedAt.present) {
      map['dismissed_at'] = Variable<int>(dismissedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotificationsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('paramsJson: $paramsJson, ')
          ..write('targetRoute: $targetRoute, ')
          ..write('createdAt: $createdAt, ')
          ..write('readAt: $readAt, ')
          ..write('dismissedAt: $dismissedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  final String key;
  final String value;
  final int updatedAt;
  const AppSetting({
    required this.key,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory AppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  AppSetting copyWith({String? key, String? value, int? updatedAt}) =>
      AppSetting(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value),
       updatedAt = Value(updatedAt);
  static Insertable<AppSetting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $TaxonomyVersionsTable taxonomyVersions = $TaxonomyVersionsTable(
    this,
  );
  late final $TaxonomyCategoriesTable taxonomyCategories =
      $TaxonomyCategoriesTable(this);
  late final $UserCategoriesTable userCategories = $UserCategoriesTable(this);
  late final $TemplateBundlesTable templateBundles = $TemplateBundlesTable(
    this,
  );
  late final $RawMessagesTable rawMessages = $RawMessagesTable(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $TransactionSplitsTable transactionSplits =
      $TransactionSplitsTable(this);
  late final $RulesTable rules = $RulesTable(this);
  late final $MerchantDictionaryTable merchantDictionary =
      $MerchantDictionaryTable(this);
  late final $PendingClassificationsTable pendingClassifications =
      $PendingClassificationsTable(this);
  late final $CryptoWalletsTable cryptoWallets = $CryptoWalletsTable(this);
  late final $CryptoAssetsTable cryptoAssets = $CryptoAssetsTable(this);
  late final $NotificationsTable notifications = $NotificationsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final Index accountsIdentity = Index(
    'accounts_identity',
    'CREATE UNIQUE INDEX accounts_identity ON accounts (bank_id, kind, last4) WHERE deleted_at IS NULL AND last4 IS NOT NULL',
  );
  late final Index accountsPrimary = Index(
    'accounts_primary',
    'CREATE UNIQUE INDEX accounts_primary ON accounts (is_primary) WHERE deleted_at IS NULL AND is_primary = 1',
  );
  late final Index transactionsRecent = Index(
    'transactions_recent',
    'CREATE INDEX transactions_recent ON transactions (occurred_at DESC) WHERE deleted_at IS NULL',
  );
  late final Index transactionsByAccount = Index(
    'transactions_by_account',
    'CREATE INDEX transactions_by_account ON transactions (account_id, occurred_at DESC)',
  );
  late final Index transactionsByCategory = Index(
    'transactions_by_category',
    'CREATE INDEX transactions_by_category ON transactions (category_id, occurred_at)',
  );
  late final Index transactionsReview = Index(
    'transactions_review',
    'CREATE INDEX transactions_review ON transactions (status) WHERE status = \'needs_review\'',
  );
  late final Index transactionsMerchant = Index(
    'transactions_merchant',
    'CREATE INDEX transactions_merchant ON transactions (merchant_key)',
  );
  late final Index transactionsFingerprint = Index(
    'transactions_fingerprint',
    'CREATE UNIQUE INDEX transactions_fingerprint ON transactions (fingerprint) WHERE deleted_at IS NULL',
  );
  late final Index userCategoriesName = Index(
    'user_categories_name',
    'CREATE UNIQUE INDEX user_categories_name ON user_categories (parent_category_id, name) WHERE deleted_at IS NULL',
  );
  late final Index rulesActiveMerchant = Index(
    'rules_active_merchant',
    'CREATE UNIQUE INDEX rules_active_merchant ON rules (merchant_key) WHERE deleted_at IS NULL AND is_active = 1',
  );
  late final Index templateBundlesActive = Index(
    'template_bundles_active',
    'CREATE UNIQUE INDEX template_bundles_active ON template_bundles (is_active) WHERE is_active = 1',
  );
  late final Index cryptoWalletsAddress = Index(
    'crypto_wallets_address',
    'CREATE UNIQUE INDEX crypto_wallets_address ON crypto_wallets (chain, network, address) WHERE deleted_at IS NULL',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    accounts,
    taxonomyVersions,
    taxonomyCategories,
    userCategories,
    templateBundles,
    rawMessages,
    transactions,
    transactionSplits,
    rules,
    merchantDictionary,
    pendingClassifications,
    cryptoWallets,
    cryptoAssets,
    notifications,
    appSettings,
    accountsIdentity,
    accountsPrimary,
    transactionsRecent,
    transactionsByAccount,
    transactionsByCategory,
    transactionsReview,
    transactionsMerchant,
    transactionsFingerprint,
    userCategoriesName,
    rulesActiveMerchant,
    templateBundlesActive,
    cryptoWalletsAddress,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'raw_messages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('transactions', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'transactions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('transaction_splits', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'transactions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('pending_classifications', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'crypto_wallets',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('crypto_assets', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$AccountsTableCreateCompanionBuilder =
    AccountsCompanion Function({
      required String id,
      required String kind,
      Value<String?> bankId,
      Value<String?> senderId,
      Value<String> alias,
      Value<String?> bin6,
      Value<String?> last4,
      Value<String?> maskedNumber,
      Value<String> colorToken,
      Value<int> isPrimary,
      Value<int> isAutoDiscovered,
      Value<String> currency,
      Value<int> initialBalanceMinor,
      Value<int?> reportedBalanceMinor,
      Value<int?> reportedBalanceAt,
      Value<int?> lastMessageAt,
      Value<int?> archivedAt,
      required int createdAt,
      required int updatedAt,
      Value<int?> deletedAt,
      Value<int> version,
      Value<int> rowid,
    });
typedef $$AccountsTableUpdateCompanionBuilder =
    AccountsCompanion Function({
      Value<String> id,
      Value<String> kind,
      Value<String?> bankId,
      Value<String?> senderId,
      Value<String> alias,
      Value<String?> bin6,
      Value<String?> last4,
      Value<String?> maskedNumber,
      Value<String> colorToken,
      Value<int> isPrimary,
      Value<int> isAutoDiscovered,
      Value<String> currency,
      Value<int> initialBalanceMinor,
      Value<int?> reportedBalanceMinor,
      Value<int?> reportedBalanceAt,
      Value<int?> lastMessageAt,
      Value<int?> archivedAt,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<int> version,
      Value<int> rowid,
    });

final class $$AccountsTableReferences
    extends BaseReferences<_$AppDatabase, $AccountsTable, Account> {
  $$AccountsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TransactionsTable, List<Transaction>>
  _transactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: $_aliasNameGenerator(db.accounts.id, db.transactions.accountId),
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AccountsTableFilterComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bankId => $composableBuilder(
    column: $table.bankId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senderId => $composableBuilder(
    column: $table.senderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get alias => $composableBuilder(
    column: $table.alias,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bin6 => $composableBuilder(
    column: $table.bin6,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get maskedNumber => $composableBuilder(
    column: $table.maskedNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isPrimary => $composableBuilder(
    column: $table.isPrimary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isAutoDiscovered => $composableBuilder(
    column: $table.isAutoDiscovered,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get initialBalanceMinor => $composableBuilder(
    column: $table.initialBalanceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reportedBalanceMinor => $composableBuilder(
    column: $table.reportedBalanceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reportedBalanceAt => $composableBuilder(
    column: $table.reportedBalanceAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastMessageAt => $composableBuilder(
    column: $table.lastMessageAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bankId => $composableBuilder(
    column: $table.bankId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senderId => $composableBuilder(
    column: $table.senderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get alias => $composableBuilder(
    column: $table.alias,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bin6 => $composableBuilder(
    column: $table.bin6,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get maskedNumber => $composableBuilder(
    column: $table.maskedNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isPrimary => $composableBuilder(
    column: $table.isPrimary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isAutoDiscovered => $composableBuilder(
    column: $table.isAutoDiscovered,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get initialBalanceMinor => $composableBuilder(
    column: $table.initialBalanceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reportedBalanceMinor => $composableBuilder(
    column: $table.reportedBalanceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reportedBalanceAt => $composableBuilder(
    column: $table.reportedBalanceAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastMessageAt => $composableBuilder(
    column: $table.lastMessageAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get bankId =>
      $composableBuilder(column: $table.bankId, builder: (column) => column);

  GeneratedColumn<String> get senderId =>
      $composableBuilder(column: $table.senderId, builder: (column) => column);

  GeneratedColumn<String> get alias =>
      $composableBuilder(column: $table.alias, builder: (column) => column);

  GeneratedColumn<String> get bin6 =>
      $composableBuilder(column: $table.bin6, builder: (column) => column);

  GeneratedColumn<String> get last4 =>
      $composableBuilder(column: $table.last4, builder: (column) => column);

  GeneratedColumn<String> get maskedNumber => $composableBuilder(
    column: $table.maskedNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isPrimary =>
      $composableBuilder(column: $table.isPrimary, builder: (column) => column);

  GeneratedColumn<int> get isAutoDiscovered => $composableBuilder(
    column: $table.isAutoDiscovered,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<int> get initialBalanceMinor => $composableBuilder(
    column: $table.initialBalanceMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reportedBalanceMinor => $composableBuilder(
    column: $table.reportedBalanceMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reportedBalanceAt => $composableBuilder(
    column: $table.reportedBalanceAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastMessageAt => $composableBuilder(
    column: $table.lastMessageAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccountsTable,
          Account,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (Account, $$AccountsTableReferences),
          Account,
          PrefetchHooks Function({bool transactionsRefs})
        > {
  $$AccountsTableTableManager(_$AppDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> bankId = const Value.absent(),
                Value<String?> senderId = const Value.absent(),
                Value<String> alias = const Value.absent(),
                Value<String?> bin6 = const Value.absent(),
                Value<String?> last4 = const Value.absent(),
                Value<String?> maskedNumber = const Value.absent(),
                Value<String> colorToken = const Value.absent(),
                Value<int> isPrimary = const Value.absent(),
                Value<int> isAutoDiscovered = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<int> initialBalanceMinor = const Value.absent(),
                Value<int?> reportedBalanceMinor = const Value.absent(),
                Value<int?> reportedBalanceAt = const Value.absent(),
                Value<int?> lastMessageAt = const Value.absent(),
                Value<int?> archivedAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                kind: kind,
                bankId: bankId,
                senderId: senderId,
                alias: alias,
                bin6: bin6,
                last4: last4,
                maskedNumber: maskedNumber,
                colorToken: colorToken,
                isPrimary: isPrimary,
                isAutoDiscovered: isAutoDiscovered,
                currency: currency,
                initialBalanceMinor: initialBalanceMinor,
                reportedBalanceMinor: reportedBalanceMinor,
                reportedBalanceAt: reportedBalanceAt,
                lastMessageAt: lastMessageAt,
                archivedAt: archivedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                version: version,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String kind,
                Value<String?> bankId = const Value.absent(),
                Value<String?> senderId = const Value.absent(),
                Value<String> alias = const Value.absent(),
                Value<String?> bin6 = const Value.absent(),
                Value<String?> last4 = const Value.absent(),
                Value<String?> maskedNumber = const Value.absent(),
                Value<String> colorToken = const Value.absent(),
                Value<int> isPrimary = const Value.absent(),
                Value<int> isAutoDiscovered = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<int> initialBalanceMinor = const Value.absent(),
                Value<int?> reportedBalanceMinor = const Value.absent(),
                Value<int?> reportedBalanceAt = const Value.absent(),
                Value<int?> lastMessageAt = const Value.absent(),
                Value<int?> archivedAt = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                kind: kind,
                bankId: bankId,
                senderId: senderId,
                alias: alias,
                bin6: bin6,
                last4: last4,
                maskedNumber: maskedNumber,
                colorToken: colorToken,
                isPrimary: isPrimary,
                isAutoDiscovered: isAutoDiscovered,
                currency: currency,
                initialBalanceMinor: initialBalanceMinor,
                reportedBalanceMinor: reportedBalanceMinor,
                reportedBalanceAt: reportedBalanceAt,
                lastMessageAt: lastMessageAt,
                archivedAt: archivedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                version: version,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$AccountsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({transactionsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (transactionsRefs) db.transactions],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (transactionsRefs)
                    await $_getPrefetchedData<
                      Account,
                      $AccountsTable,
                      Transaction
                    >(
                      currentTable: table,
                      referencedTable: $$AccountsTableReferences
                          ._transactionsRefsTable(db),
                      managerFromTypedResult: (p0) => $$AccountsTableReferences(
                        db,
                        table,
                        p0,
                      ).transactionsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.accountId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccountsTable,
      Account,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (Account, $$AccountsTableReferences),
      Account,
      PrefetchHooks Function({bool transactionsRefs})
    >;
typedef $$TaxonomyVersionsTableCreateCompanionBuilder =
    TaxonomyVersionsCompanion Function({
      Value<int> version,
      required int publishedAt,
      required String idMappingJson,
    });
typedef $$TaxonomyVersionsTableUpdateCompanionBuilder =
    TaxonomyVersionsCompanion Function({
      Value<int> version,
      Value<int> publishedAt,
      Value<String> idMappingJson,
    });

final class $$TaxonomyVersionsTableReferences
    extends
        BaseReferences<_$AppDatabase, $TaxonomyVersionsTable, TaxonomyVersion> {
  $$TaxonomyVersionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$TaxonomyCategoriesTable, List<TaxonomyCategory>>
  _taxonomyCategoriesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.taxonomyCategories,
        aliasName: $_aliasNameGenerator(
          db.taxonomyVersions.version,
          db.taxonomyCategories.taxonomyVersion,
        ),
      );

  $$TaxonomyCategoriesTableProcessedTableManager get taxonomyCategoriesRefs {
    final manager =
        $$TaxonomyCategoriesTableTableManager(
          $_db,
          $_db.taxonomyCategories,
        ).filter(
          (f) => f.taxonomyVersion.version.sqlEquals(
            $_itemColumn<int>('version')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(
      _taxonomyCategoriesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TaxonomyVersionsTableFilterComposer
    extends Composer<_$AppDatabase, $TaxonomyVersionsTable> {
  $$TaxonomyVersionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get publishedAt => $composableBuilder(
    column: $table.publishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idMappingJson => $composableBuilder(
    column: $table.idMappingJson,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> taxonomyCategoriesRefs(
    Expression<bool> Function($$TaxonomyCategoriesTableFilterComposer f) f,
  ) {
    final $$TaxonomyCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.version,
      referencedTable: $db.taxonomyCategories,
      getReferencedColumn: (t) => t.taxonomyVersion,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.taxonomyCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TaxonomyVersionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TaxonomyVersionsTable> {
  $$TaxonomyVersionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get publishedAt => $composableBuilder(
    column: $table.publishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idMappingJson => $composableBuilder(
    column: $table.idMappingJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TaxonomyVersionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TaxonomyVersionsTable> {
  $$TaxonomyVersionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get publishedAt => $composableBuilder(
    column: $table.publishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get idMappingJson => $composableBuilder(
    column: $table.idMappingJson,
    builder: (column) => column,
  );

  Expression<T> taxonomyCategoriesRefs<T extends Object>(
    Expression<T> Function($$TaxonomyCategoriesTableAnnotationComposer a) f,
  ) {
    final $$TaxonomyCategoriesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.version,
          referencedTable: $db.taxonomyCategories,
          getReferencedColumn: (t) => t.taxonomyVersion,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TaxonomyCategoriesTableAnnotationComposer(
                $db: $db,
                $table: $db.taxonomyCategories,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$TaxonomyVersionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TaxonomyVersionsTable,
          TaxonomyVersion,
          $$TaxonomyVersionsTableFilterComposer,
          $$TaxonomyVersionsTableOrderingComposer,
          $$TaxonomyVersionsTableAnnotationComposer,
          $$TaxonomyVersionsTableCreateCompanionBuilder,
          $$TaxonomyVersionsTableUpdateCompanionBuilder,
          (TaxonomyVersion, $$TaxonomyVersionsTableReferences),
          TaxonomyVersion,
          PrefetchHooks Function({bool taxonomyCategoriesRefs})
        > {
  $$TaxonomyVersionsTableTableManager(
    _$AppDatabase db,
    $TaxonomyVersionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TaxonomyVersionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TaxonomyVersionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TaxonomyVersionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> version = const Value.absent(),
                Value<int> publishedAt = const Value.absent(),
                Value<String> idMappingJson = const Value.absent(),
              }) => TaxonomyVersionsCompanion(
                version: version,
                publishedAt: publishedAt,
                idMappingJson: idMappingJson,
              ),
          createCompanionCallback:
              ({
                Value<int> version = const Value.absent(),
                required int publishedAt,
                required String idMappingJson,
              }) => TaxonomyVersionsCompanion.insert(
                version: version,
                publishedAt: publishedAt,
                idMappingJson: idMappingJson,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TaxonomyVersionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({taxonomyCategoriesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (taxonomyCategoriesRefs) db.taxonomyCategories,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (taxonomyCategoriesRefs)
                    await $_getPrefetchedData<
                      TaxonomyVersion,
                      $TaxonomyVersionsTable,
                      TaxonomyCategory
                    >(
                      currentTable: table,
                      referencedTable: $$TaxonomyVersionsTableReferences
                          ._taxonomyCategoriesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$TaxonomyVersionsTableReferences(
                            db,
                            table,
                            p0,
                          ).taxonomyCategoriesRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where(
                            (e) => e.taxonomyVersion == item.version,
                          ),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$TaxonomyVersionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TaxonomyVersionsTable,
      TaxonomyVersion,
      $$TaxonomyVersionsTableFilterComposer,
      $$TaxonomyVersionsTableOrderingComposer,
      $$TaxonomyVersionsTableAnnotationComposer,
      $$TaxonomyVersionsTableCreateCompanionBuilder,
      $$TaxonomyVersionsTableUpdateCompanionBuilder,
      (TaxonomyVersion, $$TaxonomyVersionsTableReferences),
      TaxonomyVersion,
      PrefetchHooks Function({bool taxonomyCategoriesRefs})
    >;
typedef $$TaxonomyCategoriesTableCreateCompanionBuilder =
    TaxonomyCategoriesCompanion Function({
      required String id,
      Value<String?> parentId,
      required int taxonomyVersion,
      required String labelFa,
      required String labelEn,
      Value<String?> descriptionFa,
      required String icon,
      required String colorToken,
      required String kind,
      required int sortOrder,
      required int isActive,
      Value<int> rowid,
    });
typedef $$TaxonomyCategoriesTableUpdateCompanionBuilder =
    TaxonomyCategoriesCompanion Function({
      Value<String> id,
      Value<String?> parentId,
      Value<int> taxonomyVersion,
      Value<String> labelFa,
      Value<String> labelEn,
      Value<String?> descriptionFa,
      Value<String> icon,
      Value<String> colorToken,
      Value<String> kind,
      Value<int> sortOrder,
      Value<int> isActive,
      Value<int> rowid,
    });

final class $$TaxonomyCategoriesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $TaxonomyCategoriesTable,
          TaxonomyCategory
        > {
  $$TaxonomyCategoriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TaxonomyCategoriesTable _parentIdTable(_$AppDatabase db) =>
      db.taxonomyCategories.createAlias(
        $_aliasNameGenerator(
          db.taxonomyCategories.parentId,
          db.taxonomyCategories.id,
        ),
      );

  $$TaxonomyCategoriesTableProcessedTableManager? get parentId {
    final $_column = $_itemColumn<String>('parent_id');
    if ($_column == null) return null;
    final manager = $$TaxonomyCategoriesTableTableManager(
      $_db,
      $_db.taxonomyCategories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_parentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TaxonomyVersionsTable _taxonomyVersionTable(_$AppDatabase db) =>
      db.taxonomyVersions.createAlias(
        $_aliasNameGenerator(
          db.taxonomyCategories.taxonomyVersion,
          db.taxonomyVersions.version,
        ),
      );

  $$TaxonomyVersionsTableProcessedTableManager get taxonomyVersion {
    final $_column = $_itemColumn<int>('taxonomy_version')!;

    final manager = $$TaxonomyVersionsTableTableManager(
      $_db,
      $_db.taxonomyVersions,
    ).filter((f) => f.version.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_taxonomyVersionTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$UserCategoriesTable, List<UserCategory>>
  _userCategoriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.userCategories,
    aliasName: $_aliasNameGenerator(
      db.taxonomyCategories.id,
      db.userCategories.parentCategoryId,
    ),
  );

  $$UserCategoriesTableProcessedTableManager get userCategoriesRefs {
    final manager = $$UserCategoriesTableTableManager($_db, $_db.userCategories)
        .filter(
          (f) => f.parentCategoryId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(_userCategoriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TransactionsTable, List<Transaction>>
  _transactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: $_aliasNameGenerator(
      db.taxonomyCategories.id,
      db.transactions.categoryId,
    ),
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TransactionSplitsTable, List<TransactionSplit>>
  _transactionSplitsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.transactionSplits,
        aliasName: $_aliasNameGenerator(
          db.taxonomyCategories.id,
          db.transactionSplits.categoryId,
        ),
      );

  $$TransactionSplitsTableProcessedTableManager get transactionSplitsRefs {
    final manager = $$TransactionSplitsTableTableManager(
      $_db,
      $_db.transactionSplits,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _transactionSplitsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RulesTable, List<Rule>> _rulesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.rules,
    aliasName: $_aliasNameGenerator(
      db.taxonomyCategories.id,
      db.rules.categoryId,
    ),
  );

  $$RulesTableProcessedTableManager get rulesRefs {
    final manager = $$RulesTableTableManager(
      $_db,
      $_db.rules,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_rulesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $MerchantDictionaryTable,
    List<MerchantDictionaryData>
  >
  _merchantDictionaryRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.merchantDictionary,
        aliasName: $_aliasNameGenerator(
          db.taxonomyCategories.id,
          db.merchantDictionary.categoryId,
        ),
      );

  $$MerchantDictionaryTableProcessedTableManager get merchantDictionaryRefs {
    final manager = $$MerchantDictionaryTableTableManager(
      $_db,
      $_db.merchantDictionary,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _merchantDictionaryRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TaxonomyCategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $TaxonomyCategoriesTable> {
  $$TaxonomyCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get labelFa => $composableBuilder(
    column: $table.labelFa,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get labelEn => $composableBuilder(
    column: $table.labelEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get descriptionFa => $composableBuilder(
    column: $table.descriptionFa,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  $$TaxonomyCategoriesTableFilterComposer get parentId {
    final $$TaxonomyCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentId,
      referencedTable: $db.taxonomyCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.taxonomyCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TaxonomyVersionsTableFilterComposer get taxonomyVersion {
    final $$TaxonomyVersionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.taxonomyVersion,
      referencedTable: $db.taxonomyVersions,
      getReferencedColumn: (t) => t.version,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyVersionsTableFilterComposer(
            $db: $db,
            $table: $db.taxonomyVersions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> userCategoriesRefs(
    Expression<bool> Function($$UserCategoriesTableFilterComposer f) f,
  ) {
    final $$UserCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userCategories,
      getReferencedColumn: (t) => t.parentCategoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.userCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionSplitsRefs(
    Expression<bool> Function($$TransactionSplitsTableFilterComposer f) f,
  ) {
    final $$TransactionSplitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionSplits,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionSplitsTableFilterComposer(
            $db: $db,
            $table: $db.transactionSplits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> rulesRefs(
    Expression<bool> Function($$RulesTableFilterComposer f) f,
  ) {
    final $$RulesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rules,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RulesTableFilterComposer(
            $db: $db,
            $table: $db.rules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> merchantDictionaryRefs(
    Expression<bool> Function($$MerchantDictionaryTableFilterComposer f) f,
  ) {
    final $$MerchantDictionaryTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.merchantDictionary,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MerchantDictionaryTableFilterComposer(
            $db: $db,
            $table: $db.merchantDictionary,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TaxonomyCategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $TaxonomyCategoriesTable> {
  $$TaxonomyCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get labelFa => $composableBuilder(
    column: $table.labelFa,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get labelEn => $composableBuilder(
    column: $table.labelEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get descriptionFa => $composableBuilder(
    column: $table.descriptionFa,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  $$TaxonomyCategoriesTableOrderingComposer get parentId {
    final $$TaxonomyCategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentId,
      referencedTable: $db.taxonomyCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyCategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.taxonomyCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TaxonomyVersionsTableOrderingComposer get taxonomyVersion {
    final $$TaxonomyVersionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.taxonomyVersion,
      referencedTable: $db.taxonomyVersions,
      getReferencedColumn: (t) => t.version,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyVersionsTableOrderingComposer(
            $db: $db,
            $table: $db.taxonomyVersions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TaxonomyCategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TaxonomyCategoriesTable> {
  $$TaxonomyCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get labelFa =>
      $composableBuilder(column: $table.labelFa, builder: (column) => column);

  GeneratedColumn<String> get labelEn =>
      $composableBuilder(column: $table.labelEn, builder: (column) => column);

  GeneratedColumn<String> get descriptionFa => $composableBuilder(
    column: $table.descriptionFa,
    builder: (column) => column,
  );

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => column,
  );

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  $$TaxonomyCategoriesTableAnnotationComposer get parentId {
    final $$TaxonomyCategoriesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.parentId,
          referencedTable: $db.taxonomyCategories,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TaxonomyCategoriesTableAnnotationComposer(
                $db: $db,
                $table: $db.taxonomyCategories,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$TaxonomyVersionsTableAnnotationComposer get taxonomyVersion {
    final $$TaxonomyVersionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.taxonomyVersion,
      referencedTable: $db.taxonomyVersions,
      getReferencedColumn: (t) => t.version,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyVersionsTableAnnotationComposer(
            $db: $db,
            $table: $db.taxonomyVersions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> userCategoriesRefs<T extends Object>(
    Expression<T> Function($$UserCategoriesTableAnnotationComposer a) f,
  ) {
    final $$UserCategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userCategories,
      getReferencedColumn: (t) => t.parentCategoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserCategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.userCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transactionSplitsRefs<T extends Object>(
    Expression<T> Function($$TransactionSplitsTableAnnotationComposer a) f,
  ) {
    final $$TransactionSplitsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionSplits,
          getReferencedColumn: (t) => t.categoryId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionSplitsTableAnnotationComposer(
                $db: $db,
                $table: $db.transactionSplits,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> rulesRefs<T extends Object>(
    Expression<T> Function($$RulesTableAnnotationComposer a) f,
  ) {
    final $$RulesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rules,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RulesTableAnnotationComposer(
            $db: $db,
            $table: $db.rules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> merchantDictionaryRefs<T extends Object>(
    Expression<T> Function($$MerchantDictionaryTableAnnotationComposer a) f,
  ) {
    final $$MerchantDictionaryTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.merchantDictionary,
          getReferencedColumn: (t) => t.categoryId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$MerchantDictionaryTableAnnotationComposer(
                $db: $db,
                $table: $db.merchantDictionary,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$TaxonomyCategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TaxonomyCategoriesTable,
          TaxonomyCategory,
          $$TaxonomyCategoriesTableFilterComposer,
          $$TaxonomyCategoriesTableOrderingComposer,
          $$TaxonomyCategoriesTableAnnotationComposer,
          $$TaxonomyCategoriesTableCreateCompanionBuilder,
          $$TaxonomyCategoriesTableUpdateCompanionBuilder,
          (TaxonomyCategory, $$TaxonomyCategoriesTableReferences),
          TaxonomyCategory,
          PrefetchHooks Function({
            bool parentId,
            bool taxonomyVersion,
            bool userCategoriesRefs,
            bool transactionsRefs,
            bool transactionSplitsRefs,
            bool rulesRefs,
            bool merchantDictionaryRefs,
          })
        > {
  $$TaxonomyCategoriesTableTableManager(
    _$AppDatabase db,
    $TaxonomyCategoriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TaxonomyCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TaxonomyCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TaxonomyCategoriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<int> taxonomyVersion = const Value.absent(),
                Value<String> labelFa = const Value.absent(),
                Value<String> labelEn = const Value.absent(),
                Value<String?> descriptionFa = const Value.absent(),
                Value<String> icon = const Value.absent(),
                Value<String> colorToken = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TaxonomyCategoriesCompanion(
                id: id,
                parentId: parentId,
                taxonomyVersion: taxonomyVersion,
                labelFa: labelFa,
                labelEn: labelEn,
                descriptionFa: descriptionFa,
                icon: icon,
                colorToken: colorToken,
                kind: kind,
                sortOrder: sortOrder,
                isActive: isActive,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> parentId = const Value.absent(),
                required int taxonomyVersion,
                required String labelFa,
                required String labelEn,
                Value<String?> descriptionFa = const Value.absent(),
                required String icon,
                required String colorToken,
                required String kind,
                required int sortOrder,
                required int isActive,
                Value<int> rowid = const Value.absent(),
              }) => TaxonomyCategoriesCompanion.insert(
                id: id,
                parentId: parentId,
                taxonomyVersion: taxonomyVersion,
                labelFa: labelFa,
                labelEn: labelEn,
                descriptionFa: descriptionFa,
                icon: icon,
                colorToken: colorToken,
                kind: kind,
                sortOrder: sortOrder,
                isActive: isActive,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TaxonomyCategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                parentId = false,
                taxonomyVersion = false,
                userCategoriesRefs = false,
                transactionsRefs = false,
                transactionSplitsRefs = false,
                rulesRefs = false,
                merchantDictionaryRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (userCategoriesRefs) db.userCategories,
                    if (transactionsRefs) db.transactions,
                    if (transactionSplitsRefs) db.transactionSplits,
                    if (rulesRefs) db.rules,
                    if (merchantDictionaryRefs) db.merchantDictionary,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (parentId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.parentId,
                                    referencedTable:
                                        $$TaxonomyCategoriesTableReferences
                                            ._parentIdTable(db),
                                    referencedColumn:
                                        $$TaxonomyCategoriesTableReferences
                                            ._parentIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (taxonomyVersion) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.taxonomyVersion,
                                    referencedTable:
                                        $$TaxonomyCategoriesTableReferences
                                            ._taxonomyVersionTable(db),
                                    referencedColumn:
                                        $$TaxonomyCategoriesTableReferences
                                            ._taxonomyVersionTable(db)
                                            .version,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (userCategoriesRefs)
                        await $_getPrefetchedData<
                          TaxonomyCategory,
                          $TaxonomyCategoriesTable,
                          UserCategory
                        >(
                          currentTable: table,
                          referencedTable: $$TaxonomyCategoriesTableReferences
                              ._userCategoriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TaxonomyCategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).userCategoriesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.parentCategoryId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (transactionsRefs)
                        await $_getPrefetchedData<
                          TaxonomyCategory,
                          $TaxonomyCategoriesTable,
                          Transaction
                        >(
                          currentTable: table,
                          referencedTable: $$TaxonomyCategoriesTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TaxonomyCategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.categoryId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (transactionSplitsRefs)
                        await $_getPrefetchedData<
                          TaxonomyCategory,
                          $TaxonomyCategoriesTable,
                          TransactionSplit
                        >(
                          currentTable: table,
                          referencedTable: $$TaxonomyCategoriesTableReferences
                              ._transactionSplitsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TaxonomyCategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionSplitsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.categoryId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (rulesRefs)
                        await $_getPrefetchedData<
                          TaxonomyCategory,
                          $TaxonomyCategoriesTable,
                          Rule
                        >(
                          currentTable: table,
                          referencedTable: $$TaxonomyCategoriesTableReferences
                              ._rulesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TaxonomyCategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).rulesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.categoryId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (merchantDictionaryRefs)
                        await $_getPrefetchedData<
                          TaxonomyCategory,
                          $TaxonomyCategoriesTable,
                          MerchantDictionaryData
                        >(
                          currentTable: table,
                          referencedTable: $$TaxonomyCategoriesTableReferences
                              ._merchantDictionaryRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TaxonomyCategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).merchantDictionaryRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.categoryId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TaxonomyCategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TaxonomyCategoriesTable,
      TaxonomyCategory,
      $$TaxonomyCategoriesTableFilterComposer,
      $$TaxonomyCategoriesTableOrderingComposer,
      $$TaxonomyCategoriesTableAnnotationComposer,
      $$TaxonomyCategoriesTableCreateCompanionBuilder,
      $$TaxonomyCategoriesTableUpdateCompanionBuilder,
      (TaxonomyCategory, $$TaxonomyCategoriesTableReferences),
      TaxonomyCategory,
      PrefetchHooks Function({
        bool parentId,
        bool taxonomyVersion,
        bool userCategoriesRefs,
        bool transactionsRefs,
        bool transactionSplitsRefs,
        bool rulesRefs,
        bool merchantDictionaryRefs,
      })
    >;
typedef $$UserCategoriesTableCreateCompanionBuilder =
    UserCategoriesCompanion Function({
      required String id,
      required String parentCategoryId,
      required String name,
      Value<String?> icon,
      Value<String?> colorToken,
      required int createdAt,
      required int updatedAt,
      Value<int?> deletedAt,
      Value<int> version,
      Value<int> rowid,
    });
typedef $$UserCategoriesTableUpdateCompanionBuilder =
    UserCategoriesCompanion Function({
      Value<String> id,
      Value<String> parentCategoryId,
      Value<String> name,
      Value<String?> icon,
      Value<String?> colorToken,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<int> version,
      Value<int> rowid,
    });

final class $$UserCategoriesTableReferences
    extends BaseReferences<_$AppDatabase, $UserCategoriesTable, UserCategory> {
  $$UserCategoriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TaxonomyCategoriesTable _parentCategoryIdTable(_$AppDatabase db) =>
      db.taxonomyCategories.createAlias(
        $_aliasNameGenerator(
          db.userCategories.parentCategoryId,
          db.taxonomyCategories.id,
        ),
      );

  $$TaxonomyCategoriesTableProcessedTableManager get parentCategoryId {
    final $_column = $_itemColumn<String>('parent_category_id')!;

    final manager = $$TaxonomyCategoriesTableTableManager(
      $_db,
      $_db.taxonomyCategories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_parentCategoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$TransactionsTable, List<Transaction>>
  _transactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: $_aliasNameGenerator(
      db.userCategories.id,
      db.transactions.userCategoryId,
    ),
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.userCategoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TransactionSplitsTable, List<TransactionSplit>>
  _transactionSplitsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.transactionSplits,
        aliasName: $_aliasNameGenerator(
          db.userCategories.id,
          db.transactionSplits.userCategoryId,
        ),
      );

  $$TransactionSplitsTableProcessedTableManager get transactionSplitsRefs {
    final manager = $$TransactionSplitsTableTableManager(
      $_db,
      $_db.transactionSplits,
    ).filter((f) => f.userCategoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _transactionSplitsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RulesTable, List<Rule>> _rulesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.rules,
    aliasName: $_aliasNameGenerator(
      db.userCategories.id,
      db.rules.userCategoryId,
    ),
  );

  $$RulesTableProcessedTableManager get rulesRefs {
    final manager = $$RulesTableTableManager(
      $_db,
      $_db.rules,
    ).filter((f) => f.userCategoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_rulesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$UserCategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $UserCategoriesTable> {
  $$UserCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  $$TaxonomyCategoriesTableFilterComposer get parentCategoryId {
    final $$TaxonomyCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentCategoryId,
      referencedTable: $db.taxonomyCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.taxonomyCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.userCategoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionSplitsRefs(
    Expression<bool> Function($$TransactionSplitsTableFilterComposer f) f,
  ) {
    final $$TransactionSplitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionSplits,
      getReferencedColumn: (t) => t.userCategoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionSplitsTableFilterComposer(
            $db: $db,
            $table: $db.transactionSplits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> rulesRefs(
    Expression<bool> Function($$RulesTableFilterComposer f) f,
  ) {
    final $$RulesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rules,
      getReferencedColumn: (t) => t.userCategoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RulesTableFilterComposer(
            $db: $db,
            $table: $db.rules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$UserCategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $UserCategoriesTable> {
  $$UserCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  $$TaxonomyCategoriesTableOrderingComposer get parentCategoryId {
    final $$TaxonomyCategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentCategoryId,
      referencedTable: $db.taxonomyCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyCategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.taxonomyCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserCategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserCategoriesTable> {
  $$UserCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  $$TaxonomyCategoriesTableAnnotationComposer get parentCategoryId {
    final $$TaxonomyCategoriesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.parentCategoryId,
          referencedTable: $db.taxonomyCategories,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TaxonomyCategoriesTableAnnotationComposer(
                $db: $db,
                $table: $db.taxonomyCategories,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.userCategoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transactionSplitsRefs<T extends Object>(
    Expression<T> Function($$TransactionSplitsTableAnnotationComposer a) f,
  ) {
    final $$TransactionSplitsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionSplits,
          getReferencedColumn: (t) => t.userCategoryId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionSplitsTableAnnotationComposer(
                $db: $db,
                $table: $db.transactionSplits,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> rulesRefs<T extends Object>(
    Expression<T> Function($$RulesTableAnnotationComposer a) f,
  ) {
    final $$RulesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rules,
      getReferencedColumn: (t) => t.userCategoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RulesTableAnnotationComposer(
            $db: $db,
            $table: $db.rules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$UserCategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserCategoriesTable,
          UserCategory,
          $$UserCategoriesTableFilterComposer,
          $$UserCategoriesTableOrderingComposer,
          $$UserCategoriesTableAnnotationComposer,
          $$UserCategoriesTableCreateCompanionBuilder,
          $$UserCategoriesTableUpdateCompanionBuilder,
          (UserCategory, $$UserCategoriesTableReferences),
          UserCategory,
          PrefetchHooks Function({
            bool parentCategoryId,
            bool transactionsRefs,
            bool transactionSplitsRefs,
            bool rulesRefs,
          })
        > {
  $$UserCategoriesTableTableManager(
    _$AppDatabase db,
    $UserCategoriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserCategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> parentCategoryId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<String?> colorToken = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserCategoriesCompanion(
                id: id,
                parentCategoryId: parentCategoryId,
                name: name,
                icon: icon,
                colorToken: colorToken,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                version: version,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String parentCategoryId,
                required String name,
                Value<String?> icon = const Value.absent(),
                Value<String?> colorToken = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserCategoriesCompanion.insert(
                id: id,
                parentCategoryId: parentCategoryId,
                name: name,
                icon: icon,
                colorToken: colorToken,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                version: version,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$UserCategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                parentCategoryId = false,
                transactionsRefs = false,
                transactionSplitsRefs = false,
                rulesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionsRefs) db.transactions,
                    if (transactionSplitsRefs) db.transactionSplits,
                    if (rulesRefs) db.rules,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (parentCategoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.parentCategoryId,
                                    referencedTable:
                                        $$UserCategoriesTableReferences
                                            ._parentCategoryIdTable(db),
                                    referencedColumn:
                                        $$UserCategoriesTableReferences
                                            ._parentCategoryIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionsRefs)
                        await $_getPrefetchedData<
                          UserCategory,
                          $UserCategoriesTable,
                          Transaction
                        >(
                          currentTable: table,
                          referencedTable: $$UserCategoriesTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$UserCategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.userCategoryId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (transactionSplitsRefs)
                        await $_getPrefetchedData<
                          UserCategory,
                          $UserCategoriesTable,
                          TransactionSplit
                        >(
                          currentTable: table,
                          referencedTable: $$UserCategoriesTableReferences
                              ._transactionSplitsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$UserCategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionSplitsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.userCategoryId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (rulesRefs)
                        await $_getPrefetchedData<
                          UserCategory,
                          $UserCategoriesTable,
                          Rule
                        >(
                          currentTable: table,
                          referencedTable: $$UserCategoriesTableReferences
                              ._rulesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$UserCategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).rulesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.userCategoryId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$UserCategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserCategoriesTable,
      UserCategory,
      $$UserCategoriesTableFilterComposer,
      $$UserCategoriesTableOrderingComposer,
      $$UserCategoriesTableAnnotationComposer,
      $$UserCategoriesTableCreateCompanionBuilder,
      $$UserCategoriesTableUpdateCompanionBuilder,
      (UserCategory, $$UserCategoriesTableReferences),
      UserCategory,
      PrefetchHooks Function({
        bool parentCategoryId,
        bool transactionsRefs,
        bool transactionSplitsRefs,
        bool rulesRefs,
      })
    >;
typedef $$TemplateBundlesTableCreateCompanionBuilder =
    TemplateBundlesCompanion Function({
      Value<int> version,
      required int taxonomyVersion,
      required String bundleJson,
      required String signature,
      required String keyId,
      required int verifiedAt,
      required int isActive,
    });
typedef $$TemplateBundlesTableUpdateCompanionBuilder =
    TemplateBundlesCompanion Function({
      Value<int> version,
      Value<int> taxonomyVersion,
      Value<String> bundleJson,
      Value<String> signature,
      Value<String> keyId,
      Value<int> verifiedAt,
      Value<int> isActive,
    });

final class $$TemplateBundlesTableReferences
    extends
        BaseReferences<_$AppDatabase, $TemplateBundlesTable, TemplateBundle> {
  $$TemplateBundlesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$RawMessagesTable, List<RawMessage>>
  _rawMessagesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.rawMessages,
    aliasName: $_aliasNameGenerator(
      db.templateBundles.version,
      db.rawMessages.bundleVersion,
    ),
  );

  $$RawMessagesTableProcessedTableManager get rawMessagesRefs {
    final manager = $$RawMessagesTableTableManager($_db, $_db.rawMessages)
        .filter(
          (f) =>
              f.bundleVersion.version.sqlEquals($_itemColumn<int>('version')!),
        );

    final cache = $_typedResult.readTableOrNull(_rawMessagesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TemplateBundlesTableFilterComposer
    extends Composer<_$AppDatabase, $TemplateBundlesTable> {
  $$TemplateBundlesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get taxonomyVersion => $composableBuilder(
    column: $table.taxonomyVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bundleJson => $composableBuilder(
    column: $table.bundleJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get signature => $composableBuilder(
    column: $table.signature,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get keyId => $composableBuilder(
    column: $table.keyId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get verifiedAt => $composableBuilder(
    column: $table.verifiedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> rawMessagesRefs(
    Expression<bool> Function($$RawMessagesTableFilterComposer f) f,
  ) {
    final $$RawMessagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.version,
      referencedTable: $db.rawMessages,
      getReferencedColumn: (t) => t.bundleVersion,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawMessagesTableFilterComposer(
            $db: $db,
            $table: $db.rawMessages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TemplateBundlesTableOrderingComposer
    extends Composer<_$AppDatabase, $TemplateBundlesTable> {
  $$TemplateBundlesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get taxonomyVersion => $composableBuilder(
    column: $table.taxonomyVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bundleJson => $composableBuilder(
    column: $table.bundleJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get signature => $composableBuilder(
    column: $table.signature,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get keyId => $composableBuilder(
    column: $table.keyId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get verifiedAt => $composableBuilder(
    column: $table.verifiedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TemplateBundlesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TemplateBundlesTable> {
  $$TemplateBundlesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get taxonomyVersion => $composableBuilder(
    column: $table.taxonomyVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bundleJson => $composableBuilder(
    column: $table.bundleJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get signature =>
      $composableBuilder(column: $table.signature, builder: (column) => column);

  GeneratedColumn<String> get keyId =>
      $composableBuilder(column: $table.keyId, builder: (column) => column);

  GeneratedColumn<int> get verifiedAt => $composableBuilder(
    column: $table.verifiedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  Expression<T> rawMessagesRefs<T extends Object>(
    Expression<T> Function($$RawMessagesTableAnnotationComposer a) f,
  ) {
    final $$RawMessagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.version,
      referencedTable: $db.rawMessages,
      getReferencedColumn: (t) => t.bundleVersion,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawMessagesTableAnnotationComposer(
            $db: $db,
            $table: $db.rawMessages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TemplateBundlesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TemplateBundlesTable,
          TemplateBundle,
          $$TemplateBundlesTableFilterComposer,
          $$TemplateBundlesTableOrderingComposer,
          $$TemplateBundlesTableAnnotationComposer,
          $$TemplateBundlesTableCreateCompanionBuilder,
          $$TemplateBundlesTableUpdateCompanionBuilder,
          (TemplateBundle, $$TemplateBundlesTableReferences),
          TemplateBundle,
          PrefetchHooks Function({bool rawMessagesRefs})
        > {
  $$TemplateBundlesTableTableManager(
    _$AppDatabase db,
    $TemplateBundlesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TemplateBundlesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TemplateBundlesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TemplateBundlesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> version = const Value.absent(),
                Value<int> taxonomyVersion = const Value.absent(),
                Value<String> bundleJson = const Value.absent(),
                Value<String> signature = const Value.absent(),
                Value<String> keyId = const Value.absent(),
                Value<int> verifiedAt = const Value.absent(),
                Value<int> isActive = const Value.absent(),
              }) => TemplateBundlesCompanion(
                version: version,
                taxonomyVersion: taxonomyVersion,
                bundleJson: bundleJson,
                signature: signature,
                keyId: keyId,
                verifiedAt: verifiedAt,
                isActive: isActive,
              ),
          createCompanionCallback:
              ({
                Value<int> version = const Value.absent(),
                required int taxonomyVersion,
                required String bundleJson,
                required String signature,
                required String keyId,
                required int verifiedAt,
                required int isActive,
              }) => TemplateBundlesCompanion.insert(
                version: version,
                taxonomyVersion: taxonomyVersion,
                bundleJson: bundleJson,
                signature: signature,
                keyId: keyId,
                verifiedAt: verifiedAt,
                isActive: isActive,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TemplateBundlesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({rawMessagesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (rawMessagesRefs) db.rawMessages],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (rawMessagesRefs)
                    await $_getPrefetchedData<
                      TemplateBundle,
                      $TemplateBundlesTable,
                      RawMessage
                    >(
                      currentTable: table,
                      referencedTable: $$TemplateBundlesTableReferences
                          ._rawMessagesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$TemplateBundlesTableReferences(
                            db,
                            table,
                            p0,
                          ).rawMessagesRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where(
                            (e) => e.bundleVersion == item.version,
                          ),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$TemplateBundlesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TemplateBundlesTable,
      TemplateBundle,
      $$TemplateBundlesTableFilterComposer,
      $$TemplateBundlesTableOrderingComposer,
      $$TemplateBundlesTableAnnotationComposer,
      $$TemplateBundlesTableCreateCompanionBuilder,
      $$TemplateBundlesTableUpdateCompanionBuilder,
      (TemplateBundle, $$TemplateBundlesTableReferences),
      TemplateBundle,
      PrefetchHooks Function({bool rawMessagesRefs})
    >;
typedef $$RawMessagesTableCreateCompanionBuilder =
    RawMessagesCompanion Function({
      required String id,
      required String contentHash,
      required String channel,
      required String sender,
      Value<String?> body,
      required int receivedAt,
      required String parseStatus,
      Value<String?> templateId,
      Value<int?> bundleVersion,
      required int purgeAfter,
      Value<int?> purgedAt,
      Value<int> rowid,
    });
typedef $$RawMessagesTableUpdateCompanionBuilder =
    RawMessagesCompanion Function({
      Value<String> id,
      Value<String> contentHash,
      Value<String> channel,
      Value<String> sender,
      Value<String?> body,
      Value<int> receivedAt,
      Value<String> parseStatus,
      Value<String?> templateId,
      Value<int?> bundleVersion,
      Value<int> purgeAfter,
      Value<int?> purgedAt,
      Value<int> rowid,
    });

final class $$RawMessagesTableReferences
    extends BaseReferences<_$AppDatabase, $RawMessagesTable, RawMessage> {
  $$RawMessagesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TemplateBundlesTable _bundleVersionTable(_$AppDatabase db) =>
      db.templateBundles.createAlias(
        $_aliasNameGenerator(
          db.rawMessages.bundleVersion,
          db.templateBundles.version,
        ),
      );

  $$TemplateBundlesTableProcessedTableManager? get bundleVersion {
    final $_column = $_itemColumn<int>('bundle_version');
    if ($_column == null) return null;
    final manager = $$TemplateBundlesTableTableManager(
      $_db,
      $_db.templateBundles,
    ).filter((f) => f.version.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bundleVersionTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$TransactionsTable, List<Transaction>>
  _transactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: $_aliasNameGenerator(
      db.rawMessages.id,
      db.transactions.rawMessageId,
    ),
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.rawMessageId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$RawMessagesTableFilterComposer
    extends Composer<_$AppDatabase, $RawMessagesTable> {
  $$RawMessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sender => $composableBuilder(
    column: $table.sender,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parseStatus => $composableBuilder(
    column: $table.parseStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get purgeAfter => $composableBuilder(
    column: $table.purgeAfter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get purgedAt => $composableBuilder(
    column: $table.purgedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TemplateBundlesTableFilterComposer get bundleVersion {
    final $$TemplateBundlesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bundleVersion,
      referencedTable: $db.templateBundles,
      getReferencedColumn: (t) => t.version,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TemplateBundlesTableFilterComposer(
            $db: $db,
            $table: $db.templateBundles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.rawMessageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RawMessagesTableOrderingComposer
    extends Composer<_$AppDatabase, $RawMessagesTable> {
  $$RawMessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sender => $composableBuilder(
    column: $table.sender,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parseStatus => $composableBuilder(
    column: $table.parseStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get purgeAfter => $composableBuilder(
    column: $table.purgeAfter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get purgedAt => $composableBuilder(
    column: $table.purgedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TemplateBundlesTableOrderingComposer get bundleVersion {
    final $$TemplateBundlesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bundleVersion,
      referencedTable: $db.templateBundles,
      getReferencedColumn: (t) => t.version,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TemplateBundlesTableOrderingComposer(
            $db: $db,
            $table: $db.templateBundles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RawMessagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $RawMessagesTable> {
  $$RawMessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => column,
  );

  GeneratedColumn<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => column);

  GeneratedColumn<String> get sender =>
      $composableBuilder(column: $table.sender, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get parseStatus => $composableBuilder(
    column: $table.parseStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get purgeAfter => $composableBuilder(
    column: $table.purgeAfter,
    builder: (column) => column,
  );

  GeneratedColumn<int> get purgedAt =>
      $composableBuilder(column: $table.purgedAt, builder: (column) => column);

  $$TemplateBundlesTableAnnotationComposer get bundleVersion {
    final $$TemplateBundlesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bundleVersion,
      referencedTable: $db.templateBundles,
      getReferencedColumn: (t) => t.version,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TemplateBundlesTableAnnotationComposer(
            $db: $db,
            $table: $db.templateBundles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.rawMessageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RawMessagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RawMessagesTable,
          RawMessage,
          $$RawMessagesTableFilterComposer,
          $$RawMessagesTableOrderingComposer,
          $$RawMessagesTableAnnotationComposer,
          $$RawMessagesTableCreateCompanionBuilder,
          $$RawMessagesTableUpdateCompanionBuilder,
          (RawMessage, $$RawMessagesTableReferences),
          RawMessage,
          PrefetchHooks Function({bool bundleVersion, bool transactionsRefs})
        > {
  $$RawMessagesTableTableManager(_$AppDatabase db, $RawMessagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RawMessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RawMessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RawMessagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> contentHash = const Value.absent(),
                Value<String> channel = const Value.absent(),
                Value<String> sender = const Value.absent(),
                Value<String?> body = const Value.absent(),
                Value<int> receivedAt = const Value.absent(),
                Value<String> parseStatus = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<int?> bundleVersion = const Value.absent(),
                Value<int> purgeAfter = const Value.absent(),
                Value<int?> purgedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RawMessagesCompanion(
                id: id,
                contentHash: contentHash,
                channel: channel,
                sender: sender,
                body: body,
                receivedAt: receivedAt,
                parseStatus: parseStatus,
                templateId: templateId,
                bundleVersion: bundleVersion,
                purgeAfter: purgeAfter,
                purgedAt: purgedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String contentHash,
                required String channel,
                required String sender,
                Value<String?> body = const Value.absent(),
                required int receivedAt,
                required String parseStatus,
                Value<String?> templateId = const Value.absent(),
                Value<int?> bundleVersion = const Value.absent(),
                required int purgeAfter,
                Value<int?> purgedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RawMessagesCompanion.insert(
                id: id,
                contentHash: contentHash,
                channel: channel,
                sender: sender,
                body: body,
                receivedAt: receivedAt,
                parseStatus: parseStatus,
                templateId: templateId,
                bundleVersion: bundleVersion,
                purgeAfter: purgeAfter,
                purgedAt: purgedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$RawMessagesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({bundleVersion = false, transactionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionsRefs) db.transactions,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (bundleVersion) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.bundleVersion,
                                    referencedTable:
                                        $$RawMessagesTableReferences
                                            ._bundleVersionTable(db),
                                    referencedColumn:
                                        $$RawMessagesTableReferences
                                            ._bundleVersionTable(db)
                                            .version,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionsRefs)
                        await $_getPrefetchedData<
                          RawMessage,
                          $RawMessagesTable,
                          Transaction
                        >(
                          currentTable: table,
                          referencedTable: $$RawMessagesTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$RawMessagesTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.rawMessageId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$RawMessagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RawMessagesTable,
      RawMessage,
      $$RawMessagesTableFilterComposer,
      $$RawMessagesTableOrderingComposer,
      $$RawMessagesTableAnnotationComposer,
      $$RawMessagesTableCreateCompanionBuilder,
      $$RawMessagesTableUpdateCompanionBuilder,
      (RawMessage, $$RawMessagesTableReferences),
      RawMessage,
      PrefetchHooks Function({bool bundleVersion, bool transactionsRefs})
    >;
typedef $$TransactionsTableCreateCompanionBuilder =
    TransactionsCompanion Function({
      required String id,
      Value<String?> accountId,
      required int occurredAt,
      required int capturedAt,
      required int amountMinor,
      Value<String> currency,
      required String direction,
      required String type,
      Value<String?> merchantText,
      Value<String?> merchantKey,
      Value<String?> counterpartyName,
      Value<String?> referenceCode,
      Value<String?> categoryId,
      Value<String?> userCategoryId,
      Value<String> classLevel,
      Value<double?> confidence,
      Value<String?> modelId,
      Value<String?> promptVersion,
      Value<String?> alternativesJson,
      required String status,
      required String source,
      required String fingerprint,
      Value<String?> transferGroupId,
      Value<int> isInternalTransfer,
      Value<int> isExcluded,
      Value<int> isBusiness,
      Value<String?> note,
      Value<int?> balanceAfterMinor,
      Value<String?> rawMessageId,
      required int createdAt,
      required int updatedAt,
      Value<int?> deletedAt,
      Value<int> version,
      Value<int> rowid,
    });
typedef $$TransactionsTableUpdateCompanionBuilder =
    TransactionsCompanion Function({
      Value<String> id,
      Value<String?> accountId,
      Value<int> occurredAt,
      Value<int> capturedAt,
      Value<int> amountMinor,
      Value<String> currency,
      Value<String> direction,
      Value<String> type,
      Value<String?> merchantText,
      Value<String?> merchantKey,
      Value<String?> counterpartyName,
      Value<String?> referenceCode,
      Value<String?> categoryId,
      Value<String?> userCategoryId,
      Value<String> classLevel,
      Value<double?> confidence,
      Value<String?> modelId,
      Value<String?> promptVersion,
      Value<String?> alternativesJson,
      Value<String> status,
      Value<String> source,
      Value<String> fingerprint,
      Value<String?> transferGroupId,
      Value<int> isInternalTransfer,
      Value<int> isExcluded,
      Value<int> isBusiness,
      Value<String?> note,
      Value<int?> balanceAfterMinor,
      Value<String?> rawMessageId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<int> version,
      Value<int> rowid,
    });

final class $$TransactionsTableReferences
    extends BaseReferences<_$AppDatabase, $TransactionsTable, Transaction> {
  $$TransactionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias(
        $_aliasNameGenerator(db.transactions.accountId, db.accounts.id),
      );

  $$AccountsTableProcessedTableManager? get accountId {
    final $_column = $_itemColumn<String>('account_id');
    if ($_column == null) return null;
    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TaxonomyCategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.taxonomyCategories.createAlias(
        $_aliasNameGenerator(
          db.transactions.categoryId,
          db.taxonomyCategories.id,
        ),
      );

  $$TaxonomyCategoriesTableProcessedTableManager? get categoryId {
    final $_column = $_itemColumn<String>('category_id');
    if ($_column == null) return null;
    final manager = $$TaxonomyCategoriesTableTableManager(
      $_db,
      $_db.taxonomyCategories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $UserCategoriesTable _userCategoryIdTable(_$AppDatabase db) =>
      db.userCategories.createAlias(
        $_aliasNameGenerator(
          db.transactions.userCategoryId,
          db.userCategories.id,
        ),
      );

  $$UserCategoriesTableProcessedTableManager? get userCategoryId {
    final $_column = $_itemColumn<String>('user_category_id');
    if ($_column == null) return null;
    final manager = $$UserCategoriesTableTableManager(
      $_db,
      $_db.userCategories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userCategoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $RawMessagesTable _rawMessageIdTable(_$AppDatabase db) =>
      db.rawMessages.createAlias(
        $_aliasNameGenerator(db.transactions.rawMessageId, db.rawMessages.id),
      );

  $$RawMessagesTableProcessedTableManager? get rawMessageId {
    final $_column = $_itemColumn<String>('raw_message_id');
    if ($_column == null) return null;
    final manager = $$RawMessagesTableTableManager(
      $_db,
      $_db.rawMessages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_rawMessageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$TransactionSplitsTable, List<TransactionSplit>>
  _transactionSplitsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.transactionSplits,
        aliasName: $_aliasNameGenerator(
          db.transactions.id,
          db.transactionSplits.transactionId,
        ),
      );

  $$TransactionSplitsTableProcessedTableManager get transactionSplitsRefs {
    final manager = $$TransactionSplitsTableTableManager(
      $_db,
      $_db.transactionSplits,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _transactionSplitsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $PendingClassificationsTable,
    List<PendingClassification>
  >
  _pendingClassificationsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.pendingClassifications,
        aliasName: $_aliasNameGenerator(
          db.transactions.id,
          db.pendingClassifications.transactionId,
        ),
      );

  $$PendingClassificationsTableProcessedTableManager
  get pendingClassificationsRefs {
    final manager = $$PendingClassificationsTableTableManager(
      $_db,
      $_db.pendingClassifications,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _pendingClassificationsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TransactionsTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get merchantText => $composableBuilder(
    column: $table.merchantText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get merchantKey => $composableBuilder(
    column: $table.merchantKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get counterpartyName => $composableBuilder(
    column: $table.counterpartyName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get referenceCode => $composableBuilder(
    column: $table.referenceCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get classLevel => $composableBuilder(
    column: $table.classLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelId => $composableBuilder(
    column: $table.modelId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promptVersion => $composableBuilder(
    column: $table.promptVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get alternativesJson => $composableBuilder(
    column: $table.alternativesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transferGroupId => $composableBuilder(
    column: $table.transferGroupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isInternalTransfer => $composableBuilder(
    column: $table.isInternalTransfer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isExcluded => $composableBuilder(
    column: $table.isExcluded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isBusiness => $composableBuilder(
    column: $table.isBusiness,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get balanceAfterMinor => $composableBuilder(
    column: $table.balanceAfterMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TaxonomyCategoriesTableFilterComposer get categoryId {
    final $$TaxonomyCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.taxonomyCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.taxonomyCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$UserCategoriesTableFilterComposer get userCategoryId {
    final $$UserCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userCategoryId,
      referencedTable: $db.userCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.userCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RawMessagesTableFilterComposer get rawMessageId {
    final $$RawMessagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.rawMessageId,
      referencedTable: $db.rawMessages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawMessagesTableFilterComposer(
            $db: $db,
            $table: $db.rawMessages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> transactionSplitsRefs(
    Expression<bool> Function($$TransactionSplitsTableFilterComposer f) f,
  ) {
    final $$TransactionSplitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionSplits,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionSplitsTableFilterComposer(
            $db: $db,
            $table: $db.transactionSplits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> pendingClassificationsRefs(
    Expression<bool> Function($$PendingClassificationsTableFilterComposer f) f,
  ) {
    final $$PendingClassificationsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.pendingClassifications,
          getReferencedColumn: (t) => t.transactionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$PendingClassificationsTableFilterComposer(
                $db: $db,
                $table: $db.pendingClassifications,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$TransactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchantText => $composableBuilder(
    column: $table.merchantText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchantKey => $composableBuilder(
    column: $table.merchantKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get counterpartyName => $composableBuilder(
    column: $table.counterpartyName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get referenceCode => $composableBuilder(
    column: $table.referenceCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get classLevel => $composableBuilder(
    column: $table.classLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelId => $composableBuilder(
    column: $table.modelId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promptVersion => $composableBuilder(
    column: $table.promptVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get alternativesJson => $composableBuilder(
    column: $table.alternativesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transferGroupId => $composableBuilder(
    column: $table.transferGroupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isInternalTransfer => $composableBuilder(
    column: $table.isInternalTransfer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isExcluded => $composableBuilder(
    column: $table.isExcluded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isBusiness => $composableBuilder(
    column: $table.isBusiness,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get balanceAfterMinor => $composableBuilder(
    column: $table.balanceAfterMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TaxonomyCategoriesTableOrderingComposer get categoryId {
    final $$TaxonomyCategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.taxonomyCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyCategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.taxonomyCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$UserCategoriesTableOrderingComposer get userCategoryId {
    final $$UserCategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userCategoryId,
      referencedTable: $db.userCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserCategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.userCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RawMessagesTableOrderingComposer get rawMessageId {
    final $$RawMessagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.rawMessageId,
      referencedTable: $db.rawMessages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawMessagesTableOrderingComposer(
            $db: $db,
            $table: $db.rawMessages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get merchantText => $composableBuilder(
    column: $table.merchantText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get merchantKey => $composableBuilder(
    column: $table.merchantKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get counterpartyName => $composableBuilder(
    column: $table.counterpartyName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get referenceCode => $composableBuilder(
    column: $table.referenceCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get classLevel => $composableBuilder(
    column: $table.classLevel,
    builder: (column) => column,
  );

  GeneratedColumn<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get modelId =>
      $composableBuilder(column: $table.modelId, builder: (column) => column);

  GeneratedColumn<String> get promptVersion => $composableBuilder(
    column: $table.promptVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get alternativesJson => $composableBuilder(
    column: $table.alternativesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => column,
  );

  GeneratedColumn<String> get transferGroupId => $composableBuilder(
    column: $table.transferGroupId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isInternalTransfer => $composableBuilder(
    column: $table.isInternalTransfer,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isExcluded => $composableBuilder(
    column: $table.isExcluded,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isBusiness => $composableBuilder(
    column: $table.isBusiness,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get balanceAfterMinor => $composableBuilder(
    column: $table.balanceAfterMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TaxonomyCategoriesTableAnnotationComposer get categoryId {
    final $$TaxonomyCategoriesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.categoryId,
          referencedTable: $db.taxonomyCategories,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TaxonomyCategoriesTableAnnotationComposer(
                $db: $db,
                $table: $db.taxonomyCategories,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$UserCategoriesTableAnnotationComposer get userCategoryId {
    final $$UserCategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userCategoryId,
      referencedTable: $db.userCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserCategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.userCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RawMessagesTableAnnotationComposer get rawMessageId {
    final $$RawMessagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.rawMessageId,
      referencedTable: $db.rawMessages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawMessagesTableAnnotationComposer(
            $db: $db,
            $table: $db.rawMessages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> transactionSplitsRefs<T extends Object>(
    Expression<T> Function($$TransactionSplitsTableAnnotationComposer a) f,
  ) {
    final $$TransactionSplitsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionSplits,
          getReferencedColumn: (t) => t.transactionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionSplitsTableAnnotationComposer(
                $db: $db,
                $table: $db.transactionSplits,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> pendingClassificationsRefs<T extends Object>(
    Expression<T> Function($$PendingClassificationsTableAnnotationComposer a) f,
  ) {
    final $$PendingClassificationsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.pendingClassifications,
          getReferencedColumn: (t) => t.transactionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$PendingClassificationsTableAnnotationComposer(
                $db: $db,
                $table: $db.pendingClassifications,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$TransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionsTable,
          Transaction,
          $$TransactionsTableFilterComposer,
          $$TransactionsTableOrderingComposer,
          $$TransactionsTableAnnotationComposer,
          $$TransactionsTableCreateCompanionBuilder,
          $$TransactionsTableUpdateCompanionBuilder,
          (Transaction, $$TransactionsTableReferences),
          Transaction,
          PrefetchHooks Function({
            bool accountId,
            bool categoryId,
            bool userCategoryId,
            bool rawMessageId,
            bool transactionSplitsRefs,
            bool pendingClassificationsRefs,
          })
        > {
  $$TransactionsTableTableManager(_$AppDatabase db, $TransactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<int> occurredAt = const Value.absent(),
                Value<int> capturedAt = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> merchantText = const Value.absent(),
                Value<String?> merchantKey = const Value.absent(),
                Value<String?> counterpartyName = const Value.absent(),
                Value<String?> referenceCode = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> userCategoryId = const Value.absent(),
                Value<String> classLevel = const Value.absent(),
                Value<double?> confidence = const Value.absent(),
                Value<String?> modelId = const Value.absent(),
                Value<String?> promptVersion = const Value.absent(),
                Value<String?> alternativesJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> fingerprint = const Value.absent(),
                Value<String?> transferGroupId = const Value.absent(),
                Value<int> isInternalTransfer = const Value.absent(),
                Value<int> isExcluded = const Value.absent(),
                Value<int> isBusiness = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> balanceAfterMinor = const Value.absent(),
                Value<String?> rawMessageId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion(
                id: id,
                accountId: accountId,
                occurredAt: occurredAt,
                capturedAt: capturedAt,
                amountMinor: amountMinor,
                currency: currency,
                direction: direction,
                type: type,
                merchantText: merchantText,
                merchantKey: merchantKey,
                counterpartyName: counterpartyName,
                referenceCode: referenceCode,
                categoryId: categoryId,
                userCategoryId: userCategoryId,
                classLevel: classLevel,
                confidence: confidence,
                modelId: modelId,
                promptVersion: promptVersion,
                alternativesJson: alternativesJson,
                status: status,
                source: source,
                fingerprint: fingerprint,
                transferGroupId: transferGroupId,
                isInternalTransfer: isInternalTransfer,
                isExcluded: isExcluded,
                isBusiness: isBusiness,
                note: note,
                balanceAfterMinor: balanceAfterMinor,
                rawMessageId: rawMessageId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                version: version,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> accountId = const Value.absent(),
                required int occurredAt,
                required int capturedAt,
                required int amountMinor,
                Value<String> currency = const Value.absent(),
                required String direction,
                required String type,
                Value<String?> merchantText = const Value.absent(),
                Value<String?> merchantKey = const Value.absent(),
                Value<String?> counterpartyName = const Value.absent(),
                Value<String?> referenceCode = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> userCategoryId = const Value.absent(),
                Value<String> classLevel = const Value.absent(),
                Value<double?> confidence = const Value.absent(),
                Value<String?> modelId = const Value.absent(),
                Value<String?> promptVersion = const Value.absent(),
                Value<String?> alternativesJson = const Value.absent(),
                required String status,
                required String source,
                required String fingerprint,
                Value<String?> transferGroupId = const Value.absent(),
                Value<int> isInternalTransfer = const Value.absent(),
                Value<int> isExcluded = const Value.absent(),
                Value<int> isBusiness = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> balanceAfterMinor = const Value.absent(),
                Value<String?> rawMessageId = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion.insert(
                id: id,
                accountId: accountId,
                occurredAt: occurredAt,
                capturedAt: capturedAt,
                amountMinor: amountMinor,
                currency: currency,
                direction: direction,
                type: type,
                merchantText: merchantText,
                merchantKey: merchantKey,
                counterpartyName: counterpartyName,
                referenceCode: referenceCode,
                categoryId: categoryId,
                userCategoryId: userCategoryId,
                classLevel: classLevel,
                confidence: confidence,
                modelId: modelId,
                promptVersion: promptVersion,
                alternativesJson: alternativesJson,
                status: status,
                source: source,
                fingerprint: fingerprint,
                transferGroupId: transferGroupId,
                isInternalTransfer: isInternalTransfer,
                isExcluded: isExcluded,
                isBusiness: isBusiness,
                note: note,
                balanceAfterMinor: balanceAfterMinor,
                rawMessageId: rawMessageId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                version: version,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TransactionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                accountId = false,
                categoryId = false,
                userCategoryId = false,
                rawMessageId = false,
                transactionSplitsRefs = false,
                pendingClassificationsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionSplitsRefs) db.transactionSplits,
                    if (pendingClassificationsRefs) db.pendingClassifications,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (accountId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.accountId,
                                    referencedTable:
                                        $$TransactionsTableReferences
                                            ._accountIdTable(db),
                                    referencedColumn:
                                        $$TransactionsTableReferences
                                            ._accountIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (categoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.categoryId,
                                    referencedTable:
                                        $$TransactionsTableReferences
                                            ._categoryIdTable(db),
                                    referencedColumn:
                                        $$TransactionsTableReferences
                                            ._categoryIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (userCategoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.userCategoryId,
                                    referencedTable:
                                        $$TransactionsTableReferences
                                            ._userCategoryIdTable(db),
                                    referencedColumn:
                                        $$TransactionsTableReferences
                                            ._userCategoryIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (rawMessageId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.rawMessageId,
                                    referencedTable:
                                        $$TransactionsTableReferences
                                            ._rawMessageIdTable(db),
                                    referencedColumn:
                                        $$TransactionsTableReferences
                                            ._rawMessageIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionSplitsRefs)
                        await $_getPrefetchedData<
                          Transaction,
                          $TransactionsTable,
                          TransactionSplit
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences
                              ._transactionSplitsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionSplitsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.transactionId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (pendingClassificationsRefs)
                        await $_getPrefetchedData<
                          Transaction,
                          $TransactionsTable,
                          PendingClassification
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences
                              ._pendingClassificationsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(
                                db,
                                table,
                                p0,
                              ).pendingClassificationsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.transactionId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionsTable,
      Transaction,
      $$TransactionsTableFilterComposer,
      $$TransactionsTableOrderingComposer,
      $$TransactionsTableAnnotationComposer,
      $$TransactionsTableCreateCompanionBuilder,
      $$TransactionsTableUpdateCompanionBuilder,
      (Transaction, $$TransactionsTableReferences),
      Transaction,
      PrefetchHooks Function({
        bool accountId,
        bool categoryId,
        bool userCategoryId,
        bool rawMessageId,
        bool transactionSplitsRefs,
        bool pendingClassificationsRefs,
      })
    >;
typedef $$TransactionSplitsTableCreateCompanionBuilder =
    TransactionSplitsCompanion Function({
      required String id,
      required String transactionId,
      required String categoryId,
      Value<String?> userCategoryId,
      required int amountMinor,
      required int isBusiness,
      Value<String?> note,
      required int sortOrder,
      required int createdAt,
      required int updatedAt,
      Value<int> version,
      Value<int> rowid,
    });
typedef $$TransactionSplitsTableUpdateCompanionBuilder =
    TransactionSplitsCompanion Function({
      Value<String> id,
      Value<String> transactionId,
      Value<String> categoryId,
      Value<String?> userCategoryId,
      Value<int> amountMinor,
      Value<int> isBusiness,
      Value<String?> note,
      Value<int> sortOrder,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> version,
      Value<int> rowid,
    });

final class $$TransactionSplitsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $TransactionSplitsTable,
          TransactionSplit
        > {
  $$TransactionSplitsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TransactionsTable _transactionIdTable(_$AppDatabase db) =>
      db.transactions.createAlias(
        $_aliasNameGenerator(
          db.transactionSplits.transactionId,
          db.transactions.id,
        ),
      );

  $$TransactionsTableProcessedTableManager get transactionId {
    final $_column = $_itemColumn<String>('transaction_id')!;

    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TaxonomyCategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.taxonomyCategories.createAlias(
        $_aliasNameGenerator(
          db.transactionSplits.categoryId,
          db.taxonomyCategories.id,
        ),
      );

  $$TaxonomyCategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<String>('category_id')!;

    final manager = $$TaxonomyCategoriesTableTableManager(
      $_db,
      $_db.taxonomyCategories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $UserCategoriesTable _userCategoryIdTable(_$AppDatabase db) =>
      db.userCategories.createAlias(
        $_aliasNameGenerator(
          db.transactionSplits.userCategoryId,
          db.userCategories.id,
        ),
      );

  $$UserCategoriesTableProcessedTableManager? get userCategoryId {
    final $_column = $_itemColumn<String>('user_category_id');
    if ($_column == null) return null;
    final manager = $$UserCategoriesTableTableManager(
      $_db,
      $_db.userCategories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userCategoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TransactionSplitsTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionSplitsTable> {
  $$TransactionSplitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isBusiness => $composableBuilder(
    column: $table.isBusiness,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TaxonomyCategoriesTableFilterComposer get categoryId {
    final $$TaxonomyCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.taxonomyCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.taxonomyCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$UserCategoriesTableFilterComposer get userCategoryId {
    final $$UserCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userCategoryId,
      referencedTable: $db.userCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.userCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionSplitsTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionSplitsTable> {
  $$TransactionSplitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isBusiness => $composableBuilder(
    column: $table.isBusiness,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TaxonomyCategoriesTableOrderingComposer get categoryId {
    final $$TaxonomyCategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.taxonomyCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyCategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.taxonomyCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$UserCategoriesTableOrderingComposer get userCategoryId {
    final $$UserCategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userCategoryId,
      referencedTable: $db.userCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserCategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.userCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionSplitsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionSplitsTable> {
  $$TransactionSplitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isBusiness => $composableBuilder(
    column: $table.isBusiness,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TaxonomyCategoriesTableAnnotationComposer get categoryId {
    final $$TaxonomyCategoriesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.categoryId,
          referencedTable: $db.taxonomyCategories,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TaxonomyCategoriesTableAnnotationComposer(
                $db: $db,
                $table: $db.taxonomyCategories,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$UserCategoriesTableAnnotationComposer get userCategoryId {
    final $$UserCategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userCategoryId,
      referencedTable: $db.userCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserCategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.userCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionSplitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionSplitsTable,
          TransactionSplit,
          $$TransactionSplitsTableFilterComposer,
          $$TransactionSplitsTableOrderingComposer,
          $$TransactionSplitsTableAnnotationComposer,
          $$TransactionSplitsTableCreateCompanionBuilder,
          $$TransactionSplitsTableUpdateCompanionBuilder,
          (TransactionSplit, $$TransactionSplitsTableReferences),
          TransactionSplit,
          PrefetchHooks Function({
            bool transactionId,
            bool categoryId,
            bool userCategoryId,
          })
        > {
  $$TransactionSplitsTableTableManager(
    _$AppDatabase db,
    $TransactionSplitsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionSplitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionSplitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionSplitsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> transactionId = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<String?> userCategoryId = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<int> isBusiness = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionSplitsCompanion(
                id: id,
                transactionId: transactionId,
                categoryId: categoryId,
                userCategoryId: userCategoryId,
                amountMinor: amountMinor,
                isBusiness: isBusiness,
                note: note,
                sortOrder: sortOrder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                version: version,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String transactionId,
                required String categoryId,
                Value<String?> userCategoryId = const Value.absent(),
                required int amountMinor,
                required int isBusiness,
                Value<String?> note = const Value.absent(),
                required int sortOrder,
                required int createdAt,
                required int updatedAt,
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionSplitsCompanion.insert(
                id: id,
                transactionId: transactionId,
                categoryId: categoryId,
                userCategoryId: userCategoryId,
                amountMinor: amountMinor,
                isBusiness: isBusiness,
                note: note,
                sortOrder: sortOrder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                version: version,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TransactionSplitsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                transactionId = false,
                categoryId = false,
                userCategoryId = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (transactionId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.transactionId,
                                    referencedTable:
                                        $$TransactionSplitsTableReferences
                                            ._transactionIdTable(db),
                                    referencedColumn:
                                        $$TransactionSplitsTableReferences
                                            ._transactionIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (categoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.categoryId,
                                    referencedTable:
                                        $$TransactionSplitsTableReferences
                                            ._categoryIdTable(db),
                                    referencedColumn:
                                        $$TransactionSplitsTableReferences
                                            ._categoryIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (userCategoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.userCategoryId,
                                    referencedTable:
                                        $$TransactionSplitsTableReferences
                                            ._userCategoryIdTable(db),
                                    referencedColumn:
                                        $$TransactionSplitsTableReferences
                                            ._userCategoryIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$TransactionSplitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionSplitsTable,
      TransactionSplit,
      $$TransactionSplitsTableFilterComposer,
      $$TransactionSplitsTableOrderingComposer,
      $$TransactionSplitsTableAnnotationComposer,
      $$TransactionSplitsTableCreateCompanionBuilder,
      $$TransactionSplitsTableUpdateCompanionBuilder,
      (TransactionSplit, $$TransactionSplitsTableReferences),
      TransactionSplit,
      PrefetchHooks Function({
        bool transactionId,
        bool categoryId,
        bool userCategoryId,
      })
    >;
typedef $$RulesTableCreateCompanionBuilder =
    RulesCompanion Function({
      required String id,
      required String merchantKey,
      required String categoryId,
      Value<String?> userCategoryId,
      required String origin,
      Value<int> priority,
      Value<int> isActive,
      Value<int?> hitCount,
      Value<int?> lastHitAt,
      required int createdAt,
      required int updatedAt,
      Value<int?> deletedAt,
      Value<int> version,
      Value<int> rowid,
    });
typedef $$RulesTableUpdateCompanionBuilder =
    RulesCompanion Function({
      Value<String> id,
      Value<String> merchantKey,
      Value<String> categoryId,
      Value<String?> userCategoryId,
      Value<String> origin,
      Value<int> priority,
      Value<int> isActive,
      Value<int?> hitCount,
      Value<int?> lastHitAt,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<int> version,
      Value<int> rowid,
    });

final class $$RulesTableReferences
    extends BaseReferences<_$AppDatabase, $RulesTable, Rule> {
  $$RulesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TaxonomyCategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.taxonomyCategories.createAlias(
        $_aliasNameGenerator(db.rules.categoryId, db.taxonomyCategories.id),
      );

  $$TaxonomyCategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<String>('category_id')!;

    final manager = $$TaxonomyCategoriesTableTableManager(
      $_db,
      $_db.taxonomyCategories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $UserCategoriesTable _userCategoryIdTable(_$AppDatabase db) =>
      db.userCategories.createAlias(
        $_aliasNameGenerator(db.rules.userCategoryId, db.userCategories.id),
      );

  $$UserCategoriesTableProcessedTableManager? get userCategoryId {
    final $_column = $_itemColumn<String>('user_category_id');
    if ($_column == null) return null;
    final manager = $$UserCategoriesTableTableManager(
      $_db,
      $_db.userCategories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userCategoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RulesTableFilterComposer extends Composer<_$AppDatabase, $RulesTable> {
  $$RulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get merchantKey => $composableBuilder(
    column: $table.merchantKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hitCount => $composableBuilder(
    column: $table.hitCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastHitAt => $composableBuilder(
    column: $table.lastHitAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  $$TaxonomyCategoriesTableFilterComposer get categoryId {
    final $$TaxonomyCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.taxonomyCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.taxonomyCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$UserCategoriesTableFilterComposer get userCategoryId {
    final $$UserCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userCategoryId,
      referencedTable: $db.userCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.userCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RulesTableOrderingComposer
    extends Composer<_$AppDatabase, $RulesTable> {
  $$RulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchantKey => $composableBuilder(
    column: $table.merchantKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hitCount => $composableBuilder(
    column: $table.hitCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastHitAt => $composableBuilder(
    column: $table.lastHitAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  $$TaxonomyCategoriesTableOrderingComposer get categoryId {
    final $$TaxonomyCategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.taxonomyCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyCategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.taxonomyCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$UserCategoriesTableOrderingComposer get userCategoryId {
    final $$UserCategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userCategoryId,
      referencedTable: $db.userCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserCategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.userCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $RulesTable> {
  $$RulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get merchantKey => $composableBuilder(
    column: $table.merchantKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<int> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get hitCount =>
      $composableBuilder(column: $table.hitCount, builder: (column) => column);

  GeneratedColumn<int> get lastHitAt =>
      $composableBuilder(column: $table.lastHitAt, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  $$TaxonomyCategoriesTableAnnotationComposer get categoryId {
    final $$TaxonomyCategoriesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.categoryId,
          referencedTable: $db.taxonomyCategories,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TaxonomyCategoriesTableAnnotationComposer(
                $db: $db,
                $table: $db.taxonomyCategories,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$UserCategoriesTableAnnotationComposer get userCategoryId {
    final $$UserCategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userCategoryId,
      referencedTable: $db.userCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserCategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.userCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RulesTable,
          Rule,
          $$RulesTableFilterComposer,
          $$RulesTableOrderingComposer,
          $$RulesTableAnnotationComposer,
          $$RulesTableCreateCompanionBuilder,
          $$RulesTableUpdateCompanionBuilder,
          (Rule, $$RulesTableReferences),
          Rule,
          PrefetchHooks Function({bool categoryId, bool userCategoryId})
        > {
  $$RulesTableTableManager(_$AppDatabase db, $RulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> merchantKey = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<String?> userCategoryId = const Value.absent(),
                Value<String> origin = const Value.absent(),
                Value<int> priority = const Value.absent(),
                Value<int> isActive = const Value.absent(),
                Value<int?> hitCount = const Value.absent(),
                Value<int?> lastHitAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RulesCompanion(
                id: id,
                merchantKey: merchantKey,
                categoryId: categoryId,
                userCategoryId: userCategoryId,
                origin: origin,
                priority: priority,
                isActive: isActive,
                hitCount: hitCount,
                lastHitAt: lastHitAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                version: version,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String merchantKey,
                required String categoryId,
                Value<String?> userCategoryId = const Value.absent(),
                required String origin,
                Value<int> priority = const Value.absent(),
                Value<int> isActive = const Value.absent(),
                Value<int?> hitCount = const Value.absent(),
                Value<int?> lastHitAt = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RulesCompanion.insert(
                id: id,
                merchantKey: merchantKey,
                categoryId: categoryId,
                userCategoryId: userCategoryId,
                origin: origin,
                priority: priority,
                isActive: isActive,
                hitCount: hitCount,
                lastHitAt: lastHitAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                version: version,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$RulesTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback:
              ({categoryId = false, userCategoryId = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (categoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.categoryId,
                                    referencedTable: $$RulesTableReferences
                                        ._categoryIdTable(db),
                                    referencedColumn: $$RulesTableReferences
                                        ._categoryIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (userCategoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.userCategoryId,
                                    referencedTable: $$RulesTableReferences
                                        ._userCategoryIdTable(db),
                                    referencedColumn: $$RulesTableReferences
                                        ._userCategoryIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$RulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RulesTable,
      Rule,
      $$RulesTableFilterComposer,
      $$RulesTableOrderingComposer,
      $$RulesTableAnnotationComposer,
      $$RulesTableCreateCompanionBuilder,
      $$RulesTableUpdateCompanionBuilder,
      (Rule, $$RulesTableReferences),
      Rule,
      PrefetchHooks Function({bool categoryId, bool userCategoryId})
    >;
typedef $$MerchantDictionaryTableCreateCompanionBuilder =
    MerchantDictionaryCompanion Function({
      required String merchantKey,
      required String displayNameFa,
      required String categoryId,
      required int dictionaryVersion,
      required String aliasesJson,
      Value<int> rowid,
    });
typedef $$MerchantDictionaryTableUpdateCompanionBuilder =
    MerchantDictionaryCompanion Function({
      Value<String> merchantKey,
      Value<String> displayNameFa,
      Value<String> categoryId,
      Value<int> dictionaryVersion,
      Value<String> aliasesJson,
      Value<int> rowid,
    });

final class $$MerchantDictionaryTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $MerchantDictionaryTable,
          MerchantDictionaryData
        > {
  $$MerchantDictionaryTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TaxonomyCategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.taxonomyCategories.createAlias(
        $_aliasNameGenerator(
          db.merchantDictionary.categoryId,
          db.taxonomyCategories.id,
        ),
      );

  $$TaxonomyCategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<String>('category_id')!;

    final manager = $$TaxonomyCategoriesTableTableManager(
      $_db,
      $_db.taxonomyCategories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MerchantDictionaryTableFilterComposer
    extends Composer<_$AppDatabase, $MerchantDictionaryTable> {
  $$MerchantDictionaryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get merchantKey => $composableBuilder(
    column: $table.merchantKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayNameFa => $composableBuilder(
    column: $table.displayNameFa,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dictionaryVersion => $composableBuilder(
    column: $table.dictionaryVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aliasesJson => $composableBuilder(
    column: $table.aliasesJson,
    builder: (column) => ColumnFilters(column),
  );

  $$TaxonomyCategoriesTableFilterComposer get categoryId {
    final $$TaxonomyCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.taxonomyCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.taxonomyCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantDictionaryTableOrderingComposer
    extends Composer<_$AppDatabase, $MerchantDictionaryTable> {
  $$MerchantDictionaryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get merchantKey => $composableBuilder(
    column: $table.merchantKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayNameFa => $composableBuilder(
    column: $table.displayNameFa,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dictionaryVersion => $composableBuilder(
    column: $table.dictionaryVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aliasesJson => $composableBuilder(
    column: $table.aliasesJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$TaxonomyCategoriesTableOrderingComposer get categoryId {
    final $$TaxonomyCategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.taxonomyCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaxonomyCategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.taxonomyCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantDictionaryTableAnnotationComposer
    extends Composer<_$AppDatabase, $MerchantDictionaryTable> {
  $$MerchantDictionaryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get merchantKey => $composableBuilder(
    column: $table.merchantKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayNameFa => $composableBuilder(
    column: $table.displayNameFa,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dictionaryVersion => $composableBuilder(
    column: $table.dictionaryVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get aliasesJson => $composableBuilder(
    column: $table.aliasesJson,
    builder: (column) => column,
  );

  $$TaxonomyCategoriesTableAnnotationComposer get categoryId {
    final $$TaxonomyCategoriesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.categoryId,
          referencedTable: $db.taxonomyCategories,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TaxonomyCategoriesTableAnnotationComposer(
                $db: $db,
                $table: $db.taxonomyCategories,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$MerchantDictionaryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MerchantDictionaryTable,
          MerchantDictionaryData,
          $$MerchantDictionaryTableFilterComposer,
          $$MerchantDictionaryTableOrderingComposer,
          $$MerchantDictionaryTableAnnotationComposer,
          $$MerchantDictionaryTableCreateCompanionBuilder,
          $$MerchantDictionaryTableUpdateCompanionBuilder,
          (MerchantDictionaryData, $$MerchantDictionaryTableReferences),
          MerchantDictionaryData,
          PrefetchHooks Function({bool categoryId})
        > {
  $$MerchantDictionaryTableTableManager(
    _$AppDatabase db,
    $MerchantDictionaryTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MerchantDictionaryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MerchantDictionaryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MerchantDictionaryTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> merchantKey = const Value.absent(),
                Value<String> displayNameFa = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<int> dictionaryVersion = const Value.absent(),
                Value<String> aliasesJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MerchantDictionaryCompanion(
                merchantKey: merchantKey,
                displayNameFa: displayNameFa,
                categoryId: categoryId,
                dictionaryVersion: dictionaryVersion,
                aliasesJson: aliasesJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String merchantKey,
                required String displayNameFa,
                required String categoryId,
                required int dictionaryVersion,
                required String aliasesJson,
                Value<int> rowid = const Value.absent(),
              }) => MerchantDictionaryCompanion.insert(
                merchantKey: merchantKey,
                displayNameFa: displayNameFa,
                categoryId: categoryId,
                dictionaryVersion: dictionaryVersion,
                aliasesJson: aliasesJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$MerchantDictionaryTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (categoryId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.categoryId,
                                referencedTable:
                                    $$MerchantDictionaryTableReferences
                                        ._categoryIdTable(db),
                                referencedColumn:
                                    $$MerchantDictionaryTableReferences
                                        ._categoryIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MerchantDictionaryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MerchantDictionaryTable,
      MerchantDictionaryData,
      $$MerchantDictionaryTableFilterComposer,
      $$MerchantDictionaryTableOrderingComposer,
      $$MerchantDictionaryTableAnnotationComposer,
      $$MerchantDictionaryTableCreateCompanionBuilder,
      $$MerchantDictionaryTableUpdateCompanionBuilder,
      (MerchantDictionaryData, $$MerchantDictionaryTableReferences),
      MerchantDictionaryData,
      PrefetchHooks Function({bool categoryId})
    >;
typedef $$PendingClassificationsTableCreateCompanionBuilder =
    PendingClassificationsCompanion Function({
      required String transactionId,
      required String scrubbedMerchantText,
      required int amountBucket,
      required int attempts,
      required int nextAttemptAt,
      Value<String?> jobId,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$PendingClassificationsTableUpdateCompanionBuilder =
    PendingClassificationsCompanion Function({
      Value<String> transactionId,
      Value<String> scrubbedMerchantText,
      Value<int> amountBucket,
      Value<int> attempts,
      Value<int> nextAttemptAt,
      Value<String?> jobId,
      Value<int> createdAt,
      Value<int> rowid,
    });

final class $$PendingClassificationsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $PendingClassificationsTable,
          PendingClassification
        > {
  $$PendingClassificationsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TransactionsTable _transactionIdTable(_$AppDatabase db) =>
      db.transactions.createAlias(
        $_aliasNameGenerator(
          db.pendingClassifications.transactionId,
          db.transactions.id,
        ),
      );

  $$TransactionsTableProcessedTableManager get transactionId {
    final $_column = $_itemColumn<String>('transaction_id')!;

    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PendingClassificationsTableFilterComposer
    extends Composer<_$AppDatabase, $PendingClassificationsTable> {
  $$PendingClassificationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scrubbedMerchantText => $composableBuilder(
    column: $table.scrubbedMerchantText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountBucket => $composableBuilder(
    column: $table.amountBucket,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get jobId => $composableBuilder(
    column: $table.jobId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PendingClassificationsTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingClassificationsTable> {
  $$PendingClassificationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scrubbedMerchantText => $composableBuilder(
    column: $table.scrubbedMerchantText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountBucket => $composableBuilder(
    column: $table.amountBucket,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get jobId => $composableBuilder(
    column: $table.jobId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PendingClassificationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingClassificationsTable> {
  $$PendingClassificationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scrubbedMerchantText => $composableBuilder(
    column: $table.scrubbedMerchantText,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amountBucket => $composableBuilder(
    column: $table.amountBucket,
    builder: (column) => column,
  );

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get jobId =>
      $composableBuilder(column: $table.jobId, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PendingClassificationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingClassificationsTable,
          PendingClassification,
          $$PendingClassificationsTableFilterComposer,
          $$PendingClassificationsTableOrderingComposer,
          $$PendingClassificationsTableAnnotationComposer,
          $$PendingClassificationsTableCreateCompanionBuilder,
          $$PendingClassificationsTableUpdateCompanionBuilder,
          (PendingClassification, $$PendingClassificationsTableReferences),
          PendingClassification,
          PrefetchHooks Function({bool transactionId})
        > {
  $$PendingClassificationsTableTableManager(
    _$AppDatabase db,
    $PendingClassificationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingClassificationsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$PendingClassificationsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$PendingClassificationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> transactionId = const Value.absent(),
                Value<String> scrubbedMerchantText = const Value.absent(),
                Value<int> amountBucket = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<int> nextAttemptAt = const Value.absent(),
                Value<String?> jobId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingClassificationsCompanion(
                transactionId: transactionId,
                scrubbedMerchantText: scrubbedMerchantText,
                amountBucket: amountBucket,
                attempts: attempts,
                nextAttemptAt: nextAttemptAt,
                jobId: jobId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String transactionId,
                required String scrubbedMerchantText,
                required int amountBucket,
                required int attempts,
                required int nextAttemptAt,
                Value<String?> jobId = const Value.absent(),
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => PendingClassificationsCompanion.insert(
                transactionId: transactionId,
                scrubbedMerchantText: scrubbedMerchantText,
                amountBucket: amountBucket,
                attempts: attempts,
                nextAttemptAt: nextAttemptAt,
                jobId: jobId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PendingClassificationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({transactionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (transactionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.transactionId,
                                referencedTable:
                                    $$PendingClassificationsTableReferences
                                        ._transactionIdTable(db),
                                referencedColumn:
                                    $$PendingClassificationsTableReferences
                                        ._transactionIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PendingClassificationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingClassificationsTable,
      PendingClassification,
      $$PendingClassificationsTableFilterComposer,
      $$PendingClassificationsTableOrderingComposer,
      $$PendingClassificationsTableAnnotationComposer,
      $$PendingClassificationsTableCreateCompanionBuilder,
      $$PendingClassificationsTableUpdateCompanionBuilder,
      (PendingClassification, $$PendingClassificationsTableReferences),
      PendingClassification,
      PrefetchHooks Function({bool transactionId})
    >;
typedef $$CryptoWalletsTableCreateCompanionBuilder =
    CryptoWalletsCompanion Function({
      required String id,
      required String chain,
      required String network,
      required String address,
      Value<String?> addressFormat,
      required String label,
      Value<int?> lastSyncedAt,
      required int createdAt,
      required int updatedAt,
      Value<int?> deletedAt,
      Value<int> version,
      Value<int> rowid,
    });
typedef $$CryptoWalletsTableUpdateCompanionBuilder =
    CryptoWalletsCompanion Function({
      Value<String> id,
      Value<String> chain,
      Value<String> network,
      Value<String> address,
      Value<String?> addressFormat,
      Value<String> label,
      Value<int?> lastSyncedAt,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<int> version,
      Value<int> rowid,
    });

final class $$CryptoWalletsTableReferences
    extends BaseReferences<_$AppDatabase, $CryptoWalletsTable, CryptoWallet> {
  $$CryptoWalletsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$CryptoAssetsTable, List<CryptoAsset>>
  _cryptoAssetsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.cryptoAssets,
    aliasName: $_aliasNameGenerator(
      db.cryptoWallets.id,
      db.cryptoAssets.walletId,
    ),
  );

  $$CryptoAssetsTableProcessedTableManager get cryptoAssetsRefs {
    final manager = $$CryptoAssetsTableTableManager(
      $_db,
      $_db.cryptoAssets,
    ).filter((f) => f.walletId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_cryptoAssetsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CryptoWalletsTableFilterComposer
    extends Composer<_$AppDatabase, $CryptoWalletsTable> {
  $$CryptoWalletsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chain => $composableBuilder(
    column: $table.chain,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get network => $composableBuilder(
    column: $table.network,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get addressFormat => $composableBuilder(
    column: $table.addressFormat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> cryptoAssetsRefs(
    Expression<bool> Function($$CryptoAssetsTableFilterComposer f) f,
  ) {
    final $$CryptoAssetsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cryptoAssets,
      getReferencedColumn: (t) => t.walletId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CryptoAssetsTableFilterComposer(
            $db: $db,
            $table: $db.cryptoAssets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CryptoWalletsTableOrderingComposer
    extends Composer<_$AppDatabase, $CryptoWalletsTable> {
  $$CryptoWalletsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chain => $composableBuilder(
    column: $table.chain,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get network => $composableBuilder(
    column: $table.network,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get addressFormat => $composableBuilder(
    column: $table.addressFormat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CryptoWalletsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CryptoWalletsTable> {
  $$CryptoWalletsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get chain =>
      $composableBuilder(column: $table.chain, builder: (column) => column);

  GeneratedColumn<String> get network =>
      $composableBuilder(column: $table.network, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get addressFormat => $composableBuilder(
    column: $table.addressFormat,
    builder: (column) => column,
  );

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  Expression<T> cryptoAssetsRefs<T extends Object>(
    Expression<T> Function($$CryptoAssetsTableAnnotationComposer a) f,
  ) {
    final $$CryptoAssetsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cryptoAssets,
      getReferencedColumn: (t) => t.walletId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CryptoAssetsTableAnnotationComposer(
            $db: $db,
            $table: $db.cryptoAssets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CryptoWalletsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CryptoWalletsTable,
          CryptoWallet,
          $$CryptoWalletsTableFilterComposer,
          $$CryptoWalletsTableOrderingComposer,
          $$CryptoWalletsTableAnnotationComposer,
          $$CryptoWalletsTableCreateCompanionBuilder,
          $$CryptoWalletsTableUpdateCompanionBuilder,
          (CryptoWallet, $$CryptoWalletsTableReferences),
          CryptoWallet,
          PrefetchHooks Function({bool cryptoAssetsRefs})
        > {
  $$CryptoWalletsTableTableManager(_$AppDatabase db, $CryptoWalletsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CryptoWalletsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CryptoWalletsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CryptoWalletsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> chain = const Value.absent(),
                Value<String> network = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<String?> addressFormat = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int?> lastSyncedAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CryptoWalletsCompanion(
                id: id,
                chain: chain,
                network: network,
                address: address,
                addressFormat: addressFormat,
                label: label,
                lastSyncedAt: lastSyncedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                version: version,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String chain,
                required String network,
                required String address,
                Value<String?> addressFormat = const Value.absent(),
                required String label,
                Value<int?> lastSyncedAt = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CryptoWalletsCompanion.insert(
                id: id,
                chain: chain,
                network: network,
                address: address,
                addressFormat: addressFormat,
                label: label,
                lastSyncedAt: lastSyncedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                version: version,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$CryptoWalletsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({cryptoAssetsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (cryptoAssetsRefs) db.cryptoAssets],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (cryptoAssetsRefs)
                    await $_getPrefetchedData<
                      CryptoWallet,
                      $CryptoWalletsTable,
                      CryptoAsset
                    >(
                      currentTable: table,
                      referencedTable: $$CryptoWalletsTableReferences
                          ._cryptoAssetsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CryptoWalletsTableReferences(
                            db,
                            table,
                            p0,
                          ).cryptoAssetsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.walletId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CryptoWalletsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CryptoWalletsTable,
      CryptoWallet,
      $$CryptoWalletsTableFilterComposer,
      $$CryptoWalletsTableOrderingComposer,
      $$CryptoWalletsTableAnnotationComposer,
      $$CryptoWalletsTableCreateCompanionBuilder,
      $$CryptoWalletsTableUpdateCompanionBuilder,
      (CryptoWallet, $$CryptoWalletsTableReferences),
      CryptoWallet,
      PrefetchHooks Function({bool cryptoAssetsRefs})
    >;
typedef $$CryptoAssetsTableCreateCompanionBuilder =
    CryptoAssetsCompanion Function({
      required String id,
      required String walletId,
      required String symbol,
      Value<String?> contractAddress,
      required String balanceRaw,
      required int decimals,
      Value<int?> priceIrrMinor,
      Value<int?> priceUsdCents,
      Value<int?> valueIrrMinor,
      Value<int?> valueUsdCents,
      Value<int> valueOverflow,
      Value<int?> change24hBp,
      required int isStale,
      Value<int?> pricedAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$CryptoAssetsTableUpdateCompanionBuilder =
    CryptoAssetsCompanion Function({
      Value<String> id,
      Value<String> walletId,
      Value<String> symbol,
      Value<String?> contractAddress,
      Value<String> balanceRaw,
      Value<int> decimals,
      Value<int?> priceIrrMinor,
      Value<int?> priceUsdCents,
      Value<int?> valueIrrMinor,
      Value<int?> valueUsdCents,
      Value<int> valueOverflow,
      Value<int?> change24hBp,
      Value<int> isStale,
      Value<int?> pricedAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

final class $$CryptoAssetsTableReferences
    extends BaseReferences<_$AppDatabase, $CryptoAssetsTable, CryptoAsset> {
  $$CryptoAssetsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CryptoWalletsTable _walletIdTable(_$AppDatabase db) =>
      db.cryptoWallets.createAlias(
        $_aliasNameGenerator(db.cryptoAssets.walletId, db.cryptoWallets.id),
      );

  $$CryptoWalletsTableProcessedTableManager get walletId {
    final $_column = $_itemColumn<String>('wallet_id')!;

    final manager = $$CryptoWalletsTableTableManager(
      $_db,
      $_db.cryptoWallets,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_walletIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CryptoAssetsTableFilterComposer
    extends Composer<_$AppDatabase, $CryptoAssetsTable> {
  $$CryptoAssetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get symbol => $composableBuilder(
    column: $table.symbol,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contractAddress => $composableBuilder(
    column: $table.contractAddress,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get balanceRaw => $composableBuilder(
    column: $table.balanceRaw,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get decimals => $composableBuilder(
    column: $table.decimals,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priceIrrMinor => $composableBuilder(
    column: $table.priceIrrMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priceUsdCents => $composableBuilder(
    column: $table.priceUsdCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get valueIrrMinor => $composableBuilder(
    column: $table.valueIrrMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get valueUsdCents => $composableBuilder(
    column: $table.valueUsdCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get valueOverflow => $composableBuilder(
    column: $table.valueOverflow,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get change24hBp => $composableBuilder(
    column: $table.change24hBp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isStale => $composableBuilder(
    column: $table.isStale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pricedAt => $composableBuilder(
    column: $table.pricedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CryptoWalletsTableFilterComposer get walletId {
    final $$CryptoWalletsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.walletId,
      referencedTable: $db.cryptoWallets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CryptoWalletsTableFilterComposer(
            $db: $db,
            $table: $db.cryptoWallets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CryptoAssetsTableOrderingComposer
    extends Composer<_$AppDatabase, $CryptoAssetsTable> {
  $$CryptoAssetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get symbol => $composableBuilder(
    column: $table.symbol,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contractAddress => $composableBuilder(
    column: $table.contractAddress,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get balanceRaw => $composableBuilder(
    column: $table.balanceRaw,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get decimals => $composableBuilder(
    column: $table.decimals,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priceIrrMinor => $composableBuilder(
    column: $table.priceIrrMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priceUsdCents => $composableBuilder(
    column: $table.priceUsdCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get valueIrrMinor => $composableBuilder(
    column: $table.valueIrrMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get valueUsdCents => $composableBuilder(
    column: $table.valueUsdCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get valueOverflow => $composableBuilder(
    column: $table.valueOverflow,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get change24hBp => $composableBuilder(
    column: $table.change24hBp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isStale => $composableBuilder(
    column: $table.isStale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pricedAt => $composableBuilder(
    column: $table.pricedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CryptoWalletsTableOrderingComposer get walletId {
    final $$CryptoWalletsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.walletId,
      referencedTable: $db.cryptoWallets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CryptoWalletsTableOrderingComposer(
            $db: $db,
            $table: $db.cryptoWallets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CryptoAssetsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CryptoAssetsTable> {
  $$CryptoAssetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get symbol =>
      $composableBuilder(column: $table.symbol, builder: (column) => column);

  GeneratedColumn<String> get contractAddress => $composableBuilder(
    column: $table.contractAddress,
    builder: (column) => column,
  );

  GeneratedColumn<String> get balanceRaw => $composableBuilder(
    column: $table.balanceRaw,
    builder: (column) => column,
  );

  GeneratedColumn<int> get decimals =>
      $composableBuilder(column: $table.decimals, builder: (column) => column);

  GeneratedColumn<int> get priceIrrMinor => $composableBuilder(
    column: $table.priceIrrMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get priceUsdCents => $composableBuilder(
    column: $table.priceUsdCents,
    builder: (column) => column,
  );

  GeneratedColumn<int> get valueIrrMinor => $composableBuilder(
    column: $table.valueIrrMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get valueUsdCents => $composableBuilder(
    column: $table.valueUsdCents,
    builder: (column) => column,
  );

  GeneratedColumn<int> get valueOverflow => $composableBuilder(
    column: $table.valueOverflow,
    builder: (column) => column,
  );

  GeneratedColumn<int> get change24hBp => $composableBuilder(
    column: $table.change24hBp,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isStale =>
      $composableBuilder(column: $table.isStale, builder: (column) => column);

  GeneratedColumn<int> get pricedAt =>
      $composableBuilder(column: $table.pricedAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$CryptoWalletsTableAnnotationComposer get walletId {
    final $$CryptoWalletsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.walletId,
      referencedTable: $db.cryptoWallets,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CryptoWalletsTableAnnotationComposer(
            $db: $db,
            $table: $db.cryptoWallets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CryptoAssetsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CryptoAssetsTable,
          CryptoAsset,
          $$CryptoAssetsTableFilterComposer,
          $$CryptoAssetsTableOrderingComposer,
          $$CryptoAssetsTableAnnotationComposer,
          $$CryptoAssetsTableCreateCompanionBuilder,
          $$CryptoAssetsTableUpdateCompanionBuilder,
          (CryptoAsset, $$CryptoAssetsTableReferences),
          CryptoAsset,
          PrefetchHooks Function({bool walletId})
        > {
  $$CryptoAssetsTableTableManager(_$AppDatabase db, $CryptoAssetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CryptoAssetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CryptoAssetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CryptoAssetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> walletId = const Value.absent(),
                Value<String> symbol = const Value.absent(),
                Value<String?> contractAddress = const Value.absent(),
                Value<String> balanceRaw = const Value.absent(),
                Value<int> decimals = const Value.absent(),
                Value<int?> priceIrrMinor = const Value.absent(),
                Value<int?> priceUsdCents = const Value.absent(),
                Value<int?> valueIrrMinor = const Value.absent(),
                Value<int?> valueUsdCents = const Value.absent(),
                Value<int> valueOverflow = const Value.absent(),
                Value<int?> change24hBp = const Value.absent(),
                Value<int> isStale = const Value.absent(),
                Value<int?> pricedAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CryptoAssetsCompanion(
                id: id,
                walletId: walletId,
                symbol: symbol,
                contractAddress: contractAddress,
                balanceRaw: balanceRaw,
                decimals: decimals,
                priceIrrMinor: priceIrrMinor,
                priceUsdCents: priceUsdCents,
                valueIrrMinor: valueIrrMinor,
                valueUsdCents: valueUsdCents,
                valueOverflow: valueOverflow,
                change24hBp: change24hBp,
                isStale: isStale,
                pricedAt: pricedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String walletId,
                required String symbol,
                Value<String?> contractAddress = const Value.absent(),
                required String balanceRaw,
                required int decimals,
                Value<int?> priceIrrMinor = const Value.absent(),
                Value<int?> priceUsdCents = const Value.absent(),
                Value<int?> valueIrrMinor = const Value.absent(),
                Value<int?> valueUsdCents = const Value.absent(),
                Value<int> valueOverflow = const Value.absent(),
                Value<int?> change24hBp = const Value.absent(),
                required int isStale,
                Value<int?> pricedAt = const Value.absent(),
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CryptoAssetsCompanion.insert(
                id: id,
                walletId: walletId,
                symbol: symbol,
                contractAddress: contractAddress,
                balanceRaw: balanceRaw,
                decimals: decimals,
                priceIrrMinor: priceIrrMinor,
                priceUsdCents: priceUsdCents,
                valueIrrMinor: valueIrrMinor,
                valueUsdCents: valueUsdCents,
                valueOverflow: valueOverflow,
                change24hBp: change24hBp,
                isStale: isStale,
                pricedAt: pricedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$CryptoAssetsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({walletId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (walletId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.walletId,
                                referencedTable: $$CryptoAssetsTableReferences
                                    ._walletIdTable(db),
                                referencedColumn: $$CryptoAssetsTableReferences
                                    ._walletIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CryptoAssetsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CryptoAssetsTable,
      CryptoAsset,
      $$CryptoAssetsTableFilterComposer,
      $$CryptoAssetsTableOrderingComposer,
      $$CryptoAssetsTableAnnotationComposer,
      $$CryptoAssetsTableCreateCompanionBuilder,
      $$CryptoAssetsTableUpdateCompanionBuilder,
      (CryptoAsset, $$CryptoAssetsTableReferences),
      CryptoAsset,
      PrefetchHooks Function({bool walletId})
    >;
typedef $$NotificationsTableCreateCompanionBuilder =
    NotificationsCompanion Function({
      required String id,
      required String kind,
      required String paramsJson,
      required String targetRoute,
      required int createdAt,
      Value<int?> readAt,
      Value<int?> dismissedAt,
      Value<int> rowid,
    });
typedef $$NotificationsTableUpdateCompanionBuilder =
    NotificationsCompanion Function({
      Value<String> id,
      Value<String> kind,
      Value<String> paramsJson,
      Value<String> targetRoute,
      Value<int> createdAt,
      Value<int?> readAt,
      Value<int?> dismissedAt,
      Value<int> rowid,
    });

class $$NotificationsTableFilterComposer
    extends Composer<_$AppDatabase, $NotificationsTable> {
  $$NotificationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paramsJson => $composableBuilder(
    column: $table.paramsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetRoute => $composableBuilder(
    column: $table.targetRoute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dismissedAt => $composableBuilder(
    column: $table.dismissedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NotificationsTableOrderingComposer
    extends Composer<_$AppDatabase, $NotificationsTable> {
  $$NotificationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paramsJson => $composableBuilder(
    column: $table.paramsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetRoute => $composableBuilder(
    column: $table.targetRoute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dismissedAt => $composableBuilder(
    column: $table.dismissedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NotificationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $NotificationsTable> {
  $$NotificationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get paramsJson => $composableBuilder(
    column: $table.paramsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetRoute => $composableBuilder(
    column: $table.targetRoute,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get readAt =>
      $composableBuilder(column: $table.readAt, builder: (column) => column);

  GeneratedColumn<int> get dismissedAt => $composableBuilder(
    column: $table.dismissedAt,
    builder: (column) => column,
  );
}

class $$NotificationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NotificationsTable,
          Notification,
          $$NotificationsTableFilterComposer,
          $$NotificationsTableOrderingComposer,
          $$NotificationsTableAnnotationComposer,
          $$NotificationsTableCreateCompanionBuilder,
          $$NotificationsTableUpdateCompanionBuilder,
          (
            Notification,
            BaseReferences<_$AppDatabase, $NotificationsTable, Notification>,
          ),
          Notification,
          PrefetchHooks Function()
        > {
  $$NotificationsTableTableManager(_$AppDatabase db, $NotificationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotificationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NotificationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NotificationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> paramsJson = const Value.absent(),
                Value<String> targetRoute = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int?> readAt = const Value.absent(),
                Value<int?> dismissedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NotificationsCompanion(
                id: id,
                kind: kind,
                paramsJson: paramsJson,
                targetRoute: targetRoute,
                createdAt: createdAt,
                readAt: readAt,
                dismissedAt: dismissedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String kind,
                required String paramsJson,
                required String targetRoute,
                required int createdAt,
                Value<int?> readAt = const Value.absent(),
                Value<int?> dismissedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NotificationsCompanion.insert(
                id: id,
                kind: kind,
                paramsJson: paramsJson,
                targetRoute: targetRoute,
                createdAt: createdAt,
                readAt: readAt,
                dismissedAt: dismissedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NotificationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NotificationsTable,
      Notification,
      $$NotificationsTableFilterComposer,
      $$NotificationsTableOrderingComposer,
      $$NotificationsTableAnnotationComposer,
      $$NotificationsTableCreateCompanionBuilder,
      $$NotificationsTableUpdateCompanionBuilder,
      (
        Notification,
        BaseReferences<_$AppDatabase, $NotificationsTable, Notification>,
      ),
      Notification,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String key,
      required String value,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSetting,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSetting,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
          ),
          AppSetting,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSetting,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSetting,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
      ),
      AppSetting,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$TaxonomyVersionsTableTableManager get taxonomyVersions =>
      $$TaxonomyVersionsTableTableManager(_db, _db.taxonomyVersions);
  $$TaxonomyCategoriesTableTableManager get taxonomyCategories =>
      $$TaxonomyCategoriesTableTableManager(_db, _db.taxonomyCategories);
  $$UserCategoriesTableTableManager get userCategories =>
      $$UserCategoriesTableTableManager(_db, _db.userCategories);
  $$TemplateBundlesTableTableManager get templateBundles =>
      $$TemplateBundlesTableTableManager(_db, _db.templateBundles);
  $$RawMessagesTableTableManager get rawMessages =>
      $$RawMessagesTableTableManager(_db, _db.rawMessages);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db, _db.transactions);
  $$TransactionSplitsTableTableManager get transactionSplits =>
      $$TransactionSplitsTableTableManager(_db, _db.transactionSplits);
  $$RulesTableTableManager get rules =>
      $$RulesTableTableManager(_db, _db.rules);
  $$MerchantDictionaryTableTableManager get merchantDictionary =>
      $$MerchantDictionaryTableTableManager(_db, _db.merchantDictionary);
  $$PendingClassificationsTableTableManager get pendingClassifications =>
      $$PendingClassificationsTableTableManager(
        _db,
        _db.pendingClassifications,
      );
  $$CryptoWalletsTableTableManager get cryptoWallets =>
      $$CryptoWalletsTableTableManager(_db, _db.cryptoWallets);
  $$CryptoAssetsTableTableManager get cryptoAssets =>
      $$CryptoAssetsTableTableManager(_db, _db.cryptoAssets);
  $$NotificationsTableTableManager get notifications =>
      $$NotificationsTableTableManager(_db, _db.notifications);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
}
