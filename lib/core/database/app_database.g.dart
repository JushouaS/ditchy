// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ScreenshotsTable extends Screenshots
    with TableInfo<$ScreenshotsTable, ScreenshotRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScreenshotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _assetIdMeta = const VerificationMeta(
    'assetId',
  );
  @override
  late final GeneratedColumn<String> assetId = GeneratedColumn<String>(
    'asset_id',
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
  static const VerificationMeta _fileSizeBytesMeta = const VerificationMeta(
    'fileSizeBytes',
  );
  @override
  late final GeneratedColumn<int> fileSizeBytes = GeneratedColumn<int>(
    'file_size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _ocrStatusMeta = const VerificationMeta(
    'ocrStatus',
  );
  @override
  late final GeneratedColumn<String> ocrStatus = GeneratedColumn<String>(
    'ocr_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _rawTextMeta = const VerificationMeta(
    'rawText',
  );
  @override
  late final GeneratedColumn<String> rawText = GeneratedColumn<String>(
    'raw_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('visuals'),
  );
  static const VerificationMeta _extractedActionsJsonMeta =
      const VerificationMeta('extractedActionsJson');
  @override
  late final GeneratedColumn<String> extractedActionsJson =
      GeneratedColumn<String>(
        'extracted_actions_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      );
  static const VerificationMeta _expiresAtMeta = const VerificationMeta(
    'expiresAt',
  );
  @override
  late final GeneratedColumn<int> expiresAt = GeneratedColumn<int>(
    'expires_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('active'),
  );
  static const VerificationMeta _indexedAtMeta = const VerificationMeta(
    'indexedAt',
  );
  @override
  late final GeneratedColumn<int> indexedAt = GeneratedColumn<int>(
    'indexed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    assetId,
    createdAt,
    fileSizeBytes,
    ocrStatus,
    rawText,
    category,
    extractedActionsJson,
    expiresAt,
    status,
    indexedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'screenshots';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScreenshotRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('asset_id')) {
      context.handle(
        _assetIdMeta,
        assetId.isAcceptableOrUnknown(data['asset_id']!, _assetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_assetIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('file_size_bytes')) {
      context.handle(
        _fileSizeBytesMeta,
        fileSizeBytes.isAcceptableOrUnknown(
          data['file_size_bytes']!,
          _fileSizeBytesMeta,
        ),
      );
    }
    if (data.containsKey('ocr_status')) {
      context.handle(
        _ocrStatusMeta,
        ocrStatus.isAcceptableOrUnknown(data['ocr_status']!, _ocrStatusMeta),
      );
    }
    if (data.containsKey('raw_text')) {
      context.handle(
        _rawTextMeta,
        rawText.isAcceptableOrUnknown(data['raw_text']!, _rawTextMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('extracted_actions_json')) {
      context.handle(
        _extractedActionsJsonMeta,
        extractedActionsJson.isAcceptableOrUnknown(
          data['extracted_actions_json']!,
          _extractedActionsJsonMeta,
        ),
      );
    }
    if (data.containsKey('expires_at')) {
      context.handle(
        _expiresAtMeta,
        expiresAt.isAcceptableOrUnknown(data['expires_at']!, _expiresAtMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('indexed_at')) {
      context.handle(
        _indexedAtMeta,
        indexedAt.isAcceptableOrUnknown(data['indexed_at']!, _indexedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {assetId};
  @override
  ScreenshotRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScreenshotRecord(
      assetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asset_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      fileSizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_size_bytes'],
      )!,
      ocrStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ocr_status'],
      )!,
      rawText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_text'],
      ),
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      extractedActionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extracted_actions_json'],
      )!,
      expiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expires_at'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      indexedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}indexed_at'],
      ),
    );
  }

  @override
  $ScreenshotsTable createAlias(String alias) {
    return $ScreenshotsTable(attachedDatabase, alias);
  }
}

class ScreenshotRecord extends DataClass
    implements Insertable<ScreenshotRecord> {
  /// Platform MediaStore ID (Android) or PHAsset localIdentifier (iOS).
  final String assetId;

  /// Original screenshot creation timestamp (epoch ms).
  final int createdAt;

  /// File size in bytes used for storage-reclaimed calculations.
  final int fileSizeBytes;

  /// OCR lifecycle status: `pending`, `done`, `failed`, `deferred_icloud`.
  final String ocrStatus;

  /// Raw Latin OCR text extracted strictly on-device.
  final String? rawText;

  /// Classification category: `codes`, `events`, `links`, `credentials`,
  /// `protected`, `quotes`, `visuals`.
  final String category;

  /// JSON list of `{type, label, value}` extracted actions.
  final String extractedActionsJson;

  /// Expiration timestamp (epoch ms); `null` means never expires.
  final int? expiresAt;

  /// Review status: `active`, `pinned`, `queued_for_delete`.
  final String status;

  /// Last local indexing timestamp (epoch ms).
  final int? indexedAt;
  const ScreenshotRecord({
    required this.assetId,
    required this.createdAt,
    required this.fileSizeBytes,
    required this.ocrStatus,
    this.rawText,
    required this.category,
    required this.extractedActionsJson,
    this.expiresAt,
    required this.status,
    this.indexedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['asset_id'] = Variable<String>(assetId);
    map['created_at'] = Variable<int>(createdAt);
    map['file_size_bytes'] = Variable<int>(fileSizeBytes);
    map['ocr_status'] = Variable<String>(ocrStatus);
    if (!nullToAbsent || rawText != null) {
      map['raw_text'] = Variable<String>(rawText);
    }
    map['category'] = Variable<String>(category);
    map['extracted_actions_json'] = Variable<String>(extractedActionsJson);
    if (!nullToAbsent || expiresAt != null) {
      map['expires_at'] = Variable<int>(expiresAt);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || indexedAt != null) {
      map['indexed_at'] = Variable<int>(indexedAt);
    }
    return map;
  }

  ScreenshotsCompanion toCompanion(bool nullToAbsent) {
    return ScreenshotsCompanion(
      assetId: Value(assetId),
      createdAt: Value(createdAt),
      fileSizeBytes: Value(fileSizeBytes),
      ocrStatus: Value(ocrStatus),
      rawText: rawText == null && nullToAbsent
          ? const Value.absent()
          : Value(rawText),
      category: Value(category),
      extractedActionsJson: Value(extractedActionsJson),
      expiresAt: expiresAt == null && nullToAbsent
          ? const Value.absent()
          : Value(expiresAt),
      status: Value(status),
      indexedAt: indexedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(indexedAt),
    );
  }

  factory ScreenshotRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScreenshotRecord(
      assetId: serializer.fromJson<String>(json['assetId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      fileSizeBytes: serializer.fromJson<int>(json['fileSizeBytes']),
      ocrStatus: serializer.fromJson<String>(json['ocrStatus']),
      rawText: serializer.fromJson<String?>(json['rawText']),
      category: serializer.fromJson<String>(json['category']),
      extractedActionsJson: serializer.fromJson<String>(
        json['extractedActionsJson'],
      ),
      expiresAt: serializer.fromJson<int?>(json['expiresAt']),
      status: serializer.fromJson<String>(json['status']),
      indexedAt: serializer.fromJson<int?>(json['indexedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'assetId': serializer.toJson<String>(assetId),
      'createdAt': serializer.toJson<int>(createdAt),
      'fileSizeBytes': serializer.toJson<int>(fileSizeBytes),
      'ocrStatus': serializer.toJson<String>(ocrStatus),
      'rawText': serializer.toJson<String?>(rawText),
      'category': serializer.toJson<String>(category),
      'extractedActionsJson': serializer.toJson<String>(extractedActionsJson),
      'expiresAt': serializer.toJson<int?>(expiresAt),
      'status': serializer.toJson<String>(status),
      'indexedAt': serializer.toJson<int?>(indexedAt),
    };
  }

  ScreenshotRecord copyWith({
    String? assetId,
    int? createdAt,
    int? fileSizeBytes,
    String? ocrStatus,
    Value<String?> rawText = const Value.absent(),
    String? category,
    String? extractedActionsJson,
    Value<int?> expiresAt = const Value.absent(),
    String? status,
    Value<int?> indexedAt = const Value.absent(),
  }) => ScreenshotRecord(
    assetId: assetId ?? this.assetId,
    createdAt: createdAt ?? this.createdAt,
    fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
    ocrStatus: ocrStatus ?? this.ocrStatus,
    rawText: rawText.present ? rawText.value : this.rawText,
    category: category ?? this.category,
    extractedActionsJson: extractedActionsJson ?? this.extractedActionsJson,
    expiresAt: expiresAt.present ? expiresAt.value : this.expiresAt,
    status: status ?? this.status,
    indexedAt: indexedAt.present ? indexedAt.value : this.indexedAt,
  );
  ScreenshotRecord copyWithCompanion(ScreenshotsCompanion data) {
    return ScreenshotRecord(
      assetId: data.assetId.present ? data.assetId.value : this.assetId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      fileSizeBytes: data.fileSizeBytes.present
          ? data.fileSizeBytes.value
          : this.fileSizeBytes,
      ocrStatus: data.ocrStatus.present ? data.ocrStatus.value : this.ocrStatus,
      rawText: data.rawText.present ? data.rawText.value : this.rawText,
      category: data.category.present ? data.category.value : this.category,
      extractedActionsJson: data.extractedActionsJson.present
          ? data.extractedActionsJson.value
          : this.extractedActionsJson,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
      status: data.status.present ? data.status.value : this.status,
      indexedAt: data.indexedAt.present ? data.indexedAt.value : this.indexedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScreenshotRecord(')
          ..write('assetId: $assetId, ')
          ..write('createdAt: $createdAt, ')
          ..write('fileSizeBytes: $fileSizeBytes, ')
          ..write('ocrStatus: $ocrStatus, ')
          ..write('rawText: $rawText, ')
          ..write('category: $category, ')
          ..write('extractedActionsJson: $extractedActionsJson, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('status: $status, ')
          ..write('indexedAt: $indexedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    assetId,
    createdAt,
    fileSizeBytes,
    ocrStatus,
    rawText,
    category,
    extractedActionsJson,
    expiresAt,
    status,
    indexedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScreenshotRecord &&
          other.assetId == this.assetId &&
          other.createdAt == this.createdAt &&
          other.fileSizeBytes == this.fileSizeBytes &&
          other.ocrStatus == this.ocrStatus &&
          other.rawText == this.rawText &&
          other.category == this.category &&
          other.extractedActionsJson == this.extractedActionsJson &&
          other.expiresAt == this.expiresAt &&
          other.status == this.status &&
          other.indexedAt == this.indexedAt);
}

class ScreenshotsCompanion extends UpdateCompanion<ScreenshotRecord> {
  final Value<String> assetId;
  final Value<int> createdAt;
  final Value<int> fileSizeBytes;
  final Value<String> ocrStatus;
  final Value<String?> rawText;
  final Value<String> category;
  final Value<String> extractedActionsJson;
  final Value<int?> expiresAt;
  final Value<String> status;
  final Value<int?> indexedAt;
  final Value<int> rowid;
  const ScreenshotsCompanion({
    this.assetId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.fileSizeBytes = const Value.absent(),
    this.ocrStatus = const Value.absent(),
    this.rawText = const Value.absent(),
    this.category = const Value.absent(),
    this.extractedActionsJson = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.status = const Value.absent(),
    this.indexedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScreenshotsCompanion.insert({
    required String assetId,
    required int createdAt,
    this.fileSizeBytes = const Value.absent(),
    this.ocrStatus = const Value.absent(),
    this.rawText = const Value.absent(),
    this.category = const Value.absent(),
    this.extractedActionsJson = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.status = const Value.absent(),
    this.indexedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : assetId = Value(assetId),
       createdAt = Value(createdAt);
  static Insertable<ScreenshotRecord> custom({
    Expression<String>? assetId,
    Expression<int>? createdAt,
    Expression<int>? fileSizeBytes,
    Expression<String>? ocrStatus,
    Expression<String>? rawText,
    Expression<String>? category,
    Expression<String>? extractedActionsJson,
    Expression<int>? expiresAt,
    Expression<String>? status,
    Expression<int>? indexedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (assetId != null) 'asset_id': assetId,
      if (createdAt != null) 'created_at': createdAt,
      if (fileSizeBytes != null) 'file_size_bytes': fileSizeBytes,
      if (ocrStatus != null) 'ocr_status': ocrStatus,
      if (rawText != null) 'raw_text': rawText,
      if (category != null) 'category': category,
      if (extractedActionsJson != null)
        'extracted_actions_json': extractedActionsJson,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (status != null) 'status': status,
      if (indexedAt != null) 'indexed_at': indexedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScreenshotsCompanion copyWith({
    Value<String>? assetId,
    Value<int>? createdAt,
    Value<int>? fileSizeBytes,
    Value<String>? ocrStatus,
    Value<String?>? rawText,
    Value<String>? category,
    Value<String>? extractedActionsJson,
    Value<int?>? expiresAt,
    Value<String>? status,
    Value<int?>? indexedAt,
    Value<int>? rowid,
  }) {
    return ScreenshotsCompanion(
      assetId: assetId ?? this.assetId,
      createdAt: createdAt ?? this.createdAt,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      ocrStatus: ocrStatus ?? this.ocrStatus,
      rawText: rawText ?? this.rawText,
      category: category ?? this.category,
      extractedActionsJson: extractedActionsJson ?? this.extractedActionsJson,
      expiresAt: expiresAt ?? this.expiresAt,
      status: status ?? this.status,
      indexedAt: indexedAt ?? this.indexedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (assetId.present) {
      map['asset_id'] = Variable<String>(assetId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (fileSizeBytes.present) {
      map['file_size_bytes'] = Variable<int>(fileSizeBytes.value);
    }
    if (ocrStatus.present) {
      map['ocr_status'] = Variable<String>(ocrStatus.value);
    }
    if (rawText.present) {
      map['raw_text'] = Variable<String>(rawText.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (extractedActionsJson.present) {
      map['extracted_actions_json'] = Variable<String>(
        extractedActionsJson.value,
      );
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<int>(expiresAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (indexedAt.present) {
      map['indexed_at'] = Variable<int>(indexedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScreenshotsCompanion(')
          ..write('assetId: $assetId, ')
          ..write('createdAt: $createdAt, ')
          ..write('fileSizeBytes: $fileSizeBytes, ')
          ..write('ocrStatus: $ocrStatus, ')
          ..write('rawText: $rawText, ')
          ..write('category: $category, ')
          ..write('extractedActionsJson: $extractedActionsJson, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('status: $status, ')
          ..write('indexedAt: $indexedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoryRulesTable extends CategoryRules
    with TableInfo<$CategoryRulesTable, CategoryRuleRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoryRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ttlDaysMeta = const VerificationMeta(
    'ttlDays',
  );
  @override
  late final GeneratedColumn<int> ttlDays = GeneratedColumn<int>(
    'ttl_days',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [category, ttlDays];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'category_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryRuleRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('ttl_days')) {
      context.handle(
        _ttlDaysMeta,
        ttlDays.isAcceptableOrUnknown(data['ttl_days']!, _ttlDaysMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {category};
  @override
  CategoryRuleRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRuleRecord(
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      ttlDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ttl_days'],
      ),
    );
  }

  @override
  $CategoryRulesTable createAlias(String alias) {
    return $CategoryRulesTable(attachedDatabase, alias);
  }
}

class CategoryRuleRecord extends DataClass
    implements Insertable<CategoryRuleRecord> {
  /// Category identifier matching [Screenshots.category].
  final String category;

  /// Expiration lifespan in days; `null` means never expires.
  final int? ttlDays;
  const CategoryRuleRecord({required this.category, this.ttlDays});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['category'] = Variable<String>(category);
    if (!nullToAbsent || ttlDays != null) {
      map['ttl_days'] = Variable<int>(ttlDays);
    }
    return map;
  }

  CategoryRulesCompanion toCompanion(bool nullToAbsent) {
    return CategoryRulesCompanion(
      category: Value(category),
      ttlDays: ttlDays == null && nullToAbsent
          ? const Value.absent()
          : Value(ttlDays),
    );
  }

  factory CategoryRuleRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRuleRecord(
      category: serializer.fromJson<String>(json['category']),
      ttlDays: serializer.fromJson<int?>(json['ttlDays']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'category': serializer.toJson<String>(category),
      'ttlDays': serializer.toJson<int?>(ttlDays),
    };
  }

  CategoryRuleRecord copyWith({
    String? category,
    Value<int?> ttlDays = const Value.absent(),
  }) => CategoryRuleRecord(
    category: category ?? this.category,
    ttlDays: ttlDays.present ? ttlDays.value : this.ttlDays,
  );
  CategoryRuleRecord copyWithCompanion(CategoryRulesCompanion data) {
    return CategoryRuleRecord(
      category: data.category.present ? data.category.value : this.category,
      ttlDays: data.ttlDays.present ? data.ttlDays.value : this.ttlDays,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRuleRecord(')
          ..write('category: $category, ')
          ..write('ttlDays: $ttlDays')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(category, ttlDays);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRuleRecord &&
          other.category == this.category &&
          other.ttlDays == this.ttlDays);
}

class CategoryRulesCompanion extends UpdateCompanion<CategoryRuleRecord> {
  final Value<String> category;
  final Value<int?> ttlDays;
  final Value<int> rowid;
  const CategoryRulesCompanion({
    this.category = const Value.absent(),
    this.ttlDays = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoryRulesCompanion.insert({
    required String category,
    this.ttlDays = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : category = Value(category);
  static Insertable<CategoryRuleRecord> custom({
    Expression<String>? category,
    Expression<int>? ttlDays,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (category != null) 'category': category,
      if (ttlDays != null) 'ttl_days': ttlDays,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoryRulesCompanion copyWith({
    Value<String>? category,
    Value<int?>? ttlDays,
    Value<int>? rowid,
  }) {
    return CategoryRulesCompanion(
      category: category ?? this.category,
      ttlDays: ttlDays ?? this.ttlDays,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (ttlDays.present) {
      map['ttl_days'] = Variable<int>(ttlDays.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRulesCompanion(')
          ..write('category: $category, ')
          ..write('ttlDays: $ttlDays, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppStatsTableTable extends AppStatsTable
    with TableInfo<$AppStatsTableTable, AppStatsRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppStatsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _totalBytesReclaimedMeta =
      const VerificationMeta('totalBytesReclaimed');
  @override
  late final GeneratedColumn<int> totalBytesReclaimed = GeneratedColumn<int>(
    'total_bytes_reclaimed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalScreenshotsDeletedMeta =
      const VerificationMeta('totalScreenshotsDeleted');
  @override
  late final GeneratedColumn<int> totalScreenshotsDeleted =
      GeneratedColumn<int>(
        'total_screenshots_deleted',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        defaultValue: const Constant(0),
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    totalBytesReclaimed,
    totalScreenshotsDeleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_stats';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppStatsRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('total_bytes_reclaimed')) {
      context.handle(
        _totalBytesReclaimedMeta,
        totalBytesReclaimed.isAcceptableOrUnknown(
          data['total_bytes_reclaimed']!,
          _totalBytesReclaimedMeta,
        ),
      );
    }
    if (data.containsKey('total_screenshots_deleted')) {
      context.handle(
        _totalScreenshotsDeletedMeta,
        totalScreenshotsDeleted.isAcceptableOrUnknown(
          data['total_screenshots_deleted']!,
          _totalScreenshotsDeletedMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppStatsRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppStatsRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      totalBytesReclaimed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_bytes_reclaimed'],
      )!,
      totalScreenshotsDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_screenshots_deleted'],
      )!,
    );
  }

  @override
  $AppStatsTableTable createAlias(String alias) {
    return $AppStatsTableTable(attachedDatabase, alias);
  }
}

class AppStatsRecord extends DataClass implements Insertable<AppStatsRecord> {
  final int id;
  final int totalBytesReclaimed;
  final int totalScreenshotsDeleted;
  const AppStatsRecord({
    required this.id,
    required this.totalBytesReclaimed,
    required this.totalScreenshotsDeleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['total_bytes_reclaimed'] = Variable<int>(totalBytesReclaimed);
    map['total_screenshots_deleted'] = Variable<int>(totalScreenshotsDeleted);
    return map;
  }

  AppStatsTableCompanion toCompanion(bool nullToAbsent) {
    return AppStatsTableCompanion(
      id: Value(id),
      totalBytesReclaimed: Value(totalBytesReclaimed),
      totalScreenshotsDeleted: Value(totalScreenshotsDeleted),
    );
  }

  factory AppStatsRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppStatsRecord(
      id: serializer.fromJson<int>(json['id']),
      totalBytesReclaimed: serializer.fromJson<int>(
        json['totalBytesReclaimed'],
      ),
      totalScreenshotsDeleted: serializer.fromJson<int>(
        json['totalScreenshotsDeleted'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'totalBytesReclaimed': serializer.toJson<int>(totalBytesReclaimed),
      'totalScreenshotsDeleted': serializer.toJson<int>(
        totalScreenshotsDeleted,
      ),
    };
  }

  AppStatsRecord copyWith({
    int? id,
    int? totalBytesReclaimed,
    int? totalScreenshotsDeleted,
  }) => AppStatsRecord(
    id: id ?? this.id,
    totalBytesReclaimed: totalBytesReclaimed ?? this.totalBytesReclaimed,
    totalScreenshotsDeleted:
        totalScreenshotsDeleted ?? this.totalScreenshotsDeleted,
  );
  AppStatsRecord copyWithCompanion(AppStatsTableCompanion data) {
    return AppStatsRecord(
      id: data.id.present ? data.id.value : this.id,
      totalBytesReclaimed: data.totalBytesReclaimed.present
          ? data.totalBytesReclaimed.value
          : this.totalBytesReclaimed,
      totalScreenshotsDeleted: data.totalScreenshotsDeleted.present
          ? data.totalScreenshotsDeleted.value
          : this.totalScreenshotsDeleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppStatsRecord(')
          ..write('id: $id, ')
          ..write('totalBytesReclaimed: $totalBytesReclaimed, ')
          ..write('totalScreenshotsDeleted: $totalScreenshotsDeleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, totalBytesReclaimed, totalScreenshotsDeleted);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppStatsRecord &&
          other.id == this.id &&
          other.totalBytesReclaimed == this.totalBytesReclaimed &&
          other.totalScreenshotsDeleted == this.totalScreenshotsDeleted);
}

class AppStatsTableCompanion extends UpdateCompanion<AppStatsRecord> {
  final Value<int> id;
  final Value<int> totalBytesReclaimed;
  final Value<int> totalScreenshotsDeleted;
  const AppStatsTableCompanion({
    this.id = const Value.absent(),
    this.totalBytesReclaimed = const Value.absent(),
    this.totalScreenshotsDeleted = const Value.absent(),
  });
  AppStatsTableCompanion.insert({
    this.id = const Value.absent(),
    this.totalBytesReclaimed = const Value.absent(),
    this.totalScreenshotsDeleted = const Value.absent(),
  });
  static Insertable<AppStatsRecord> custom({
    Expression<int>? id,
    Expression<int>? totalBytesReclaimed,
    Expression<int>? totalScreenshotsDeleted,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (totalBytesReclaimed != null)
        'total_bytes_reclaimed': totalBytesReclaimed,
      if (totalScreenshotsDeleted != null)
        'total_screenshots_deleted': totalScreenshotsDeleted,
    });
  }

  AppStatsTableCompanion copyWith({
    Value<int>? id,
    Value<int>? totalBytesReclaimed,
    Value<int>? totalScreenshotsDeleted,
  }) {
    return AppStatsTableCompanion(
      id: id ?? this.id,
      totalBytesReclaimed: totalBytesReclaimed ?? this.totalBytesReclaimed,
      totalScreenshotsDeleted:
          totalScreenshotsDeleted ?? this.totalScreenshotsDeleted,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (totalBytesReclaimed.present) {
      map['total_bytes_reclaimed'] = Variable<int>(totalBytesReclaimed.value);
    }
    if (totalScreenshotsDeleted.present) {
      map['total_screenshots_deleted'] = Variable<int>(
        totalScreenshotsDeleted.value,
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppStatsTableCompanion(')
          ..write('id: $id, ')
          ..write('totalBytesReclaimed: $totalBytesReclaimed, ')
          ..write('totalScreenshotsDeleted: $totalScreenshotsDeleted')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ScreenshotsTable screenshots = $ScreenshotsTable(this);
  late final $CategoryRulesTable categoryRules = $CategoryRulesTable(this);
  late final $AppStatsTableTable appStatsTable = $AppStatsTableTable(this);
  late final ScreenshotsDao screenshotsDao = ScreenshotsDao(
    this as AppDatabase,
  );
  late final CategoryRulesDao categoryRulesDao = CategoryRulesDao(
    this as AppDatabase,
  );
  late final AppStatsDao appStatsDao = AppStatsDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    screenshots,
    categoryRules,
    appStatsTable,
  ];
}

typedef $$ScreenshotsTableCreateCompanionBuilder =
    ScreenshotsCompanion Function({
      required String assetId,
      required int createdAt,
      Value<int> fileSizeBytes,
      Value<String> ocrStatus,
      Value<String?> rawText,
      Value<String> category,
      Value<String> extractedActionsJson,
      Value<int?> expiresAt,
      Value<String> status,
      Value<int?> indexedAt,
      Value<int> rowid,
    });
typedef $$ScreenshotsTableUpdateCompanionBuilder =
    ScreenshotsCompanion Function({
      Value<String> assetId,
      Value<int> createdAt,
      Value<int> fileSizeBytes,
      Value<String> ocrStatus,
      Value<String?> rawText,
      Value<String> category,
      Value<String> extractedActionsJson,
      Value<int?> expiresAt,
      Value<String> status,
      Value<int?> indexedAt,
      Value<int> rowid,
    });

class $$ScreenshotsTableFilterComposer
    extends Composer<_$AppDatabase, $ScreenshotsTable> {
  $$ScreenshotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get assetId => $composableBuilder(
    column: $table.assetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fileSizeBytes => $composableBuilder(
    column: $table.fileSizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ocrStatus => $composableBuilder(
    column: $table.ocrStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawText => $composableBuilder(
    column: $table.rawText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get extractedActionsJson => $composableBuilder(
    column: $table.extractedActionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get indexedAt => $composableBuilder(
    column: $table.indexedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ScreenshotsTableOrderingComposer
    extends Composer<_$AppDatabase, $ScreenshotsTable> {
  $$ScreenshotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get assetId => $composableBuilder(
    column: $table.assetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fileSizeBytes => $composableBuilder(
    column: $table.fileSizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ocrStatus => $composableBuilder(
    column: $table.ocrStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawText => $composableBuilder(
    column: $table.rawText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extractedActionsJson => $composableBuilder(
    column: $table.extractedActionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get indexedAt => $composableBuilder(
    column: $table.indexedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ScreenshotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScreenshotsTable> {
  $$ScreenshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get assetId =>
      $composableBuilder(column: $table.assetId, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get fileSizeBytes => $composableBuilder(
    column: $table.fileSizeBytes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ocrStatus =>
      $composableBuilder(column: $table.ocrStatus, builder: (column) => column);

  GeneratedColumn<String> get rawText =>
      $composableBuilder(column: $table.rawText, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get extractedActionsJson => $composableBuilder(
    column: $table.extractedActionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get indexedAt =>
      $composableBuilder(column: $table.indexedAt, builder: (column) => column);
}

class $$ScreenshotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScreenshotsTable,
          ScreenshotRecord,
          $$ScreenshotsTableFilterComposer,
          $$ScreenshotsTableOrderingComposer,
          $$ScreenshotsTableAnnotationComposer,
          $$ScreenshotsTableCreateCompanionBuilder,
          $$ScreenshotsTableUpdateCompanionBuilder,
          (
            ScreenshotRecord,
            BaseReferences<_$AppDatabase, $ScreenshotsTable, ScreenshotRecord>,
          ),
          ScreenshotRecord,
          PrefetchHooks Function()
        > {
  $$ScreenshotsTableTableManager(_$AppDatabase db, $ScreenshotsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScreenshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScreenshotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScreenshotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> assetId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> fileSizeBytes = const Value.absent(),
                Value<String> ocrStatus = const Value.absent(),
                Value<String?> rawText = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> extractedActionsJson = const Value.absent(),
                Value<int?> expiresAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int?> indexedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScreenshotsCompanion(
                assetId: assetId,
                createdAt: createdAt,
                fileSizeBytes: fileSizeBytes,
                ocrStatus: ocrStatus,
                rawText: rawText,
                category: category,
                extractedActionsJson: extractedActionsJson,
                expiresAt: expiresAt,
                status: status,
                indexedAt: indexedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String assetId,
                required int createdAt,
                Value<int> fileSizeBytes = const Value.absent(),
                Value<String> ocrStatus = const Value.absent(),
                Value<String?> rawText = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> extractedActionsJson = const Value.absent(),
                Value<int?> expiresAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int?> indexedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScreenshotsCompanion.insert(
                assetId: assetId,
                createdAt: createdAt,
                fileSizeBytes: fileSizeBytes,
                ocrStatus: ocrStatus,
                rawText: rawText,
                category: category,
                extractedActionsJson: extractedActionsJson,
                expiresAt: expiresAt,
                status: status,
                indexedAt: indexedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScreenshotsTable, ScreenshotRecord>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ScreenshotsTable,
                    ScreenshotRecord
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ScreenshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScreenshotsTable,
      ScreenshotRecord,
      $$ScreenshotsTableFilterComposer,
      $$ScreenshotsTableOrderingComposer,
      $$ScreenshotsTableAnnotationComposer,
      $$ScreenshotsTableCreateCompanionBuilder,
      $$ScreenshotsTableUpdateCompanionBuilder,
      (
        ScreenshotRecord,
        BaseReferences<_$AppDatabase, $ScreenshotsTable, ScreenshotRecord>,
      ),
      ScreenshotRecord,
      PrefetchHooks Function()
    >;
typedef $$CategoryRulesTableCreateCompanionBuilder =
    CategoryRulesCompanion Function({
      required String category,
      Value<int?> ttlDays,
      Value<int> rowid,
    });
typedef $$CategoryRulesTableUpdateCompanionBuilder =
    CategoryRulesCompanion Function({
      Value<String> category,
      Value<int?> ttlDays,
      Value<int> rowid,
    });

class $$CategoryRulesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoryRulesTable> {
  $$CategoryRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ttlDays => $composableBuilder(
    column: $table.ttlDays,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CategoryRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoryRulesTable> {
  $$CategoryRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ttlDays => $composableBuilder(
    column: $table.ttlDays,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoryRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoryRulesTable> {
  $$CategoryRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<int> get ttlDays =>
      $composableBuilder(column: $table.ttlDays, builder: (column) => column);
}

class $$CategoryRulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoryRulesTable,
          CategoryRuleRecord,
          $$CategoryRulesTableFilterComposer,
          $$CategoryRulesTableOrderingComposer,
          $$CategoryRulesTableAnnotationComposer,
          $$CategoryRulesTableCreateCompanionBuilder,
          $$CategoryRulesTableUpdateCompanionBuilder,
          (
            CategoryRuleRecord,
            BaseReferences<
              _$AppDatabase,
              $CategoryRulesTable,
              CategoryRuleRecord
            >,
          ),
          CategoryRuleRecord,
          PrefetchHooks Function()
        > {
  $$CategoryRulesTableTableManager(_$AppDatabase db, $CategoryRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoryRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoryRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoryRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> category = const Value.absent(),
                Value<int?> ttlDays = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoryRulesCompanion(
                category: category,
                ttlDays: ttlDays,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String category,
                Value<int?> ttlDays = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoryRulesCompanion.insert(
                category: category,
                ttlDays: ttlDays,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoryRulesTable, CategoryRuleRecord>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CategoryRulesTable,
                    CategoryRuleRecord
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CategoryRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoryRulesTable,
      CategoryRuleRecord,
      $$CategoryRulesTableFilterComposer,
      $$CategoryRulesTableOrderingComposer,
      $$CategoryRulesTableAnnotationComposer,
      $$CategoryRulesTableCreateCompanionBuilder,
      $$CategoryRulesTableUpdateCompanionBuilder,
      (
        CategoryRuleRecord,
        BaseReferences<_$AppDatabase, $CategoryRulesTable, CategoryRuleRecord>,
      ),
      CategoryRuleRecord,
      PrefetchHooks Function()
    >;
typedef $$AppStatsTableTableCreateCompanionBuilder =
    AppStatsTableCompanion Function({
      Value<int> id,
      Value<int> totalBytesReclaimed,
      Value<int> totalScreenshotsDeleted,
    });
typedef $$AppStatsTableTableUpdateCompanionBuilder =
    AppStatsTableCompanion Function({
      Value<int> id,
      Value<int> totalBytesReclaimed,
      Value<int> totalScreenshotsDeleted,
    });

class $$AppStatsTableTableFilterComposer
    extends Composer<_$AppDatabase, $AppStatsTableTable> {
  $$AppStatsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalBytesReclaimed => $composableBuilder(
    column: $table.totalBytesReclaimed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalScreenshotsDeleted => $composableBuilder(
    column: $table.totalScreenshotsDeleted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppStatsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $AppStatsTableTable> {
  $$AppStatsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalBytesReclaimed => $composableBuilder(
    column: $table.totalBytesReclaimed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalScreenshotsDeleted => $composableBuilder(
    column: $table.totalScreenshotsDeleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppStatsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppStatsTableTable> {
  $$AppStatsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get totalBytesReclaimed => $composableBuilder(
    column: $table.totalBytesReclaimed,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalScreenshotsDeleted => $composableBuilder(
    column: $table.totalScreenshotsDeleted,
    builder: (column) => column,
  );
}

class $$AppStatsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppStatsTableTable,
          AppStatsRecord,
          $$AppStatsTableTableFilterComposer,
          $$AppStatsTableTableOrderingComposer,
          $$AppStatsTableTableAnnotationComposer,
          $$AppStatsTableTableCreateCompanionBuilder,
          $$AppStatsTableTableUpdateCompanionBuilder,
          (
            AppStatsRecord,
            BaseReferences<_$AppDatabase, $AppStatsTableTable, AppStatsRecord>,
          ),
          AppStatsRecord,
          PrefetchHooks Function()
        > {
  $$AppStatsTableTableTableManager(_$AppDatabase db, $AppStatsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppStatsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppStatsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppStatsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> totalBytesReclaimed = const Value.absent(),
                Value<int> totalScreenshotsDeleted = const Value.absent(),
              }) => AppStatsTableCompanion(
                id: id,
                totalBytesReclaimed: totalBytesReclaimed,
                totalScreenshotsDeleted: totalScreenshotsDeleted,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> totalBytesReclaimed = const Value.absent(),
                Value<int> totalScreenshotsDeleted = const Value.absent(),
              }) => AppStatsTableCompanion.insert(
                id: id,
                totalBytesReclaimed: totalBytesReclaimed,
                totalScreenshotsDeleted: totalScreenshotsDeleted,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppStatsTableTable, AppStatsRecord>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AppStatsTableTable,
                    AppStatsRecord
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppStatsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppStatsTableTable,
      AppStatsRecord,
      $$AppStatsTableTableFilterComposer,
      $$AppStatsTableTableOrderingComposer,
      $$AppStatsTableTableAnnotationComposer,
      $$AppStatsTableTableCreateCompanionBuilder,
      $$AppStatsTableTableUpdateCompanionBuilder,
      (
        AppStatsRecord,
        BaseReferences<_$AppDatabase, $AppStatsTableTable, AppStatsRecord>,
      ),
      AppStatsRecord,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ScreenshotsTableTableManager get screenshots =>
      $$ScreenshotsTableTableManager(_db, _db.screenshots);
  $$CategoryRulesTableTableManager get categoryRules =>
      $$CategoryRulesTableTableManager(_db, _db.categoryRules);
  $$AppStatsTableTableTableManager get appStatsTable =>
      $$AppStatsTableTableTableManager(_db, _db.appStatsTable);
}
