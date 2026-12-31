// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'drift_db.dart';

// ignore_for_file: type=lint
class $ReadRecordsTable extends ReadRecords
    with TableInfo<$ReadRecordsTable, ReadRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerMeta = const VerificationMeta('owner');
  @override
  late final GeneratedColumn<String> owner = GeneratedColumn<String>(
    'owner',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _uuidMeta = const VerificationMeta('uuid');
  @override
  late final GeneratedColumn<String> uuid = GeneratedColumn<String>(
    'uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: const Uuid().v4,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startAtMicrosMeta = const VerificationMeta(
    'startAtMicros',
  );
  @override
  late final GeneratedColumn<int> startAtMicros = GeneratedColumn<int>(
    'start_at_micros',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endAtMicrosMeta = const VerificationMeta(
    'endAtMicros',
  );
  @override
  late final GeneratedColumn<int> endAtMicros = GeneratedColumn<int>(
    'end_at_micros',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statisticDateMeta = const VerificationMeta(
    'statisticDate',
  );
  @override
  late final GeneratedColumn<String> statisticDate = GeneratedColumn<String>(
    'statistic_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dailyDurationMicrosMeta =
      const VerificationMeta('dailyDurationMicros');
  @override
  late final GeneratedColumn<int> dailyDurationMicros = GeneratedColumn<int>(
    'daily_duration_micros',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startReasonMeta = const VerificationMeta(
    'startReason',
  );
  @override
  late final GeneratedColumn<String> startReason = GeneratedColumn<String>(
    'start_reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startPositionMeta = const VerificationMeta(
    'startPosition',
  );
  @override
  late final GeneratedColumn<String> startPosition = GeneratedColumn<String>(
    'start_position',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startPositionNameMeta = const VerificationMeta(
    'startPositionName',
  );
  @override
  late final GeneratedColumn<String> startPositionName =
      GeneratedColumn<String>(
        'start_position_name',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _endReasonMeta = const VerificationMeta(
    'endReason',
  );
  @override
  late final GeneratedColumn<String> endReason = GeneratedColumn<String>(
    'end_reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endPositionMeta = const VerificationMeta(
    'endPosition',
  );
  @override
  late final GeneratedColumn<String> endPosition = GeneratedColumn<String>(
    'end_position',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endPositionNameMeta = const VerificationMeta(
    'endPositionName',
  );
  @override
  late final GeneratedColumn<String> endPositionName = GeneratedColumn<String>(
    'end_position_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deviceMeta = const VerificationMeta('device');
  @override
  late final GeneratedColumn<String> device = GeneratedColumn<String>(
    'device',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ReadCountType, String> countType =
      GeneratedColumn<String>(
        'count_type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('word'),
      ).withConverter<ReadCountType>($ReadRecordsTable.$convertercountType);
  static const VerificationMeta _readCountMeta = const VerificationMeta(
    'readCount',
  );
  @override
  late final GeneratedColumn<int> readCount = GeneratedColumn<int>(
    'read_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<int> syncState = GeneratedColumn<int>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    owner,
    uuid,
    id,
    bookId,
    startAtMicros,
    endAtMicros,
    statisticDate,
    dailyDurationMicros,
    startReason,
    startPosition,
    startPositionName,
    endReason,
    endPosition,
    endPositionName,
    device,
    countType,
    readCount,
    syncState,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'read_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReadRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner')) {
      context.handle(
        _ownerMeta,
        owner.isAcceptableOrUnknown(data['owner']!, _ownerMeta),
      );
    }
    if (data.containsKey('uuid')) {
      context.handle(
        _uuidMeta,
        uuid.isAcceptableOrUnknown(data['uuid']!, _uuidMeta),
      );
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('start_at_micros')) {
      context.handle(
        _startAtMicrosMeta,
        startAtMicros.isAcceptableOrUnknown(
          data['start_at_micros']!,
          _startAtMicrosMeta,
        ),
      );
    }
    if (data.containsKey('end_at_micros')) {
      context.handle(
        _endAtMicrosMeta,
        endAtMicros.isAcceptableOrUnknown(
          data['end_at_micros']!,
          _endAtMicrosMeta,
        ),
      );
    }
    if (data.containsKey('statistic_date')) {
      context.handle(
        _statisticDateMeta,
        statisticDate.isAcceptableOrUnknown(
          data['statistic_date']!,
          _statisticDateMeta,
        ),
      );
    }
    if (data.containsKey('daily_duration_micros')) {
      context.handle(
        _dailyDurationMicrosMeta,
        dailyDurationMicros.isAcceptableOrUnknown(
          data['daily_duration_micros']!,
          _dailyDurationMicrosMeta,
        ),
      );
    }
    if (data.containsKey('start_reason')) {
      context.handle(
        _startReasonMeta,
        startReason.isAcceptableOrUnknown(
          data['start_reason']!,
          _startReasonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startReasonMeta);
    }
    if (data.containsKey('start_position')) {
      context.handle(
        _startPositionMeta,
        startPosition.isAcceptableOrUnknown(
          data['start_position']!,
          _startPositionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startPositionMeta);
    }
    if (data.containsKey('start_position_name')) {
      context.handle(
        _startPositionNameMeta,
        startPositionName.isAcceptableOrUnknown(
          data['start_position_name']!,
          _startPositionNameMeta,
        ),
      );
    }
    if (data.containsKey('end_reason')) {
      context.handle(
        _endReasonMeta,
        endReason.isAcceptableOrUnknown(data['end_reason']!, _endReasonMeta),
      );
    } else if (isInserting) {
      context.missing(_endReasonMeta);
    }
    if (data.containsKey('end_position')) {
      context.handle(
        _endPositionMeta,
        endPosition.isAcceptableOrUnknown(
          data['end_position']!,
          _endPositionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_endPositionMeta);
    }
    if (data.containsKey('end_position_name')) {
      context.handle(
        _endPositionNameMeta,
        endPositionName.isAcceptableOrUnknown(
          data['end_position_name']!,
          _endPositionNameMeta,
        ),
      );
    }
    if (data.containsKey('device')) {
      context.handle(
        _deviceMeta,
        device.isAcceptableOrUnknown(data['device']!, _deviceMeta),
      );
    }
    if (data.containsKey('read_count')) {
      context.handle(
        _readCountMeta,
        readCount.isAcceptableOrUnknown(data['read_count']!, _readCountMeta),
      );
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {owner, uuid},
  ];
  @override
  ReadRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadRecord(
      owner: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner'],
      )!,
      uuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uuid'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      startAtMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_at_micros'],
      ),
      endAtMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_at_micros'],
      ),
      statisticDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}statistic_date'],
      ),
      dailyDurationMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}daily_duration_micros'],
      ),
      startReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_reason'],
      )!,
      startPosition: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_position'],
      )!,
      startPositionName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_position_name'],
      ),
      endReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_reason'],
      )!,
      endPosition: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_position'],
      )!,
      endPositionName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_position_name'],
      ),
      device: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device'],
      ),
      countType: $ReadRecordsTable.$convertercountType.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}count_type'],
        )!,
      ),
      readCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}read_count'],
      )!,
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_state'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ReadRecordsTable createAlias(String alias) {
    return $ReadRecordsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ReadCountType, String, String> $convertercountType =
      const EnumNameConverter<ReadCountType>(ReadCountType.values);
}

class ReadRecord extends DataClass implements Insertable<ReadRecord> {
  final String owner;
  final String uuid;
  final int id;
  final String bookId;
  final int? startAtMicros;
  final int? endAtMicros;
  final String? statisticDate;
  final int? dailyDurationMicros;
  final String startReason;

  /// 逻辑位置 x 与可选分页后缀，见 [EpubReaderIndex.encodeStored]
  final String startPosition;

  /// 开始位置名称
  final String? startPositionName;

  /// 结束原因
  final String endReason;
  final String endPosition;

  /// 结束位置名称
  final String? endPositionName;

  /// 上报用：平台 + 设备信息
  final String? device;
  final ReadCountType countType;
  final int readCount;

  /// 同步状态：0 待上传，1 已确认，-1 等待备份对账
  final int syncState;

  /// 创建时间
  final DateTime createdAt;

  /// 修改时间
  final DateTime updatedAt;
  const ReadRecord({
    required this.owner,
    required this.uuid,
    required this.id,
    required this.bookId,
    this.startAtMicros,
    this.endAtMicros,
    this.statisticDate,
    this.dailyDurationMicros,
    required this.startReason,
    required this.startPosition,
    this.startPositionName,
    required this.endReason,
    required this.endPosition,
    this.endPositionName,
    this.device,
    required this.countType,
    required this.readCount,
    required this.syncState,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner'] = Variable<String>(owner);
    map['uuid'] = Variable<String>(uuid);
    map['id'] = Variable<int>(id);
    map['book_id'] = Variable<String>(bookId);
    if (!nullToAbsent || startAtMicros != null) {
      map['start_at_micros'] = Variable<int>(startAtMicros);
    }
    if (!nullToAbsent || endAtMicros != null) {
      map['end_at_micros'] = Variable<int>(endAtMicros);
    }
    if (!nullToAbsent || statisticDate != null) {
      map['statistic_date'] = Variable<String>(statisticDate);
    }
    if (!nullToAbsent || dailyDurationMicros != null) {
      map['daily_duration_micros'] = Variable<int>(dailyDurationMicros);
    }
    map['start_reason'] = Variable<String>(startReason);
    map['start_position'] = Variable<String>(startPosition);
    if (!nullToAbsent || startPositionName != null) {
      map['start_position_name'] = Variable<String>(startPositionName);
    }
    map['end_reason'] = Variable<String>(endReason);
    map['end_position'] = Variable<String>(endPosition);
    if (!nullToAbsent || endPositionName != null) {
      map['end_position_name'] = Variable<String>(endPositionName);
    }
    if (!nullToAbsent || device != null) {
      map['device'] = Variable<String>(device);
    }
    {
      map['count_type'] = Variable<String>(
        $ReadRecordsTable.$convertercountType.toSql(countType),
      );
    }
    map['read_count'] = Variable<int>(readCount);
    map['sync_state'] = Variable<int>(syncState);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ReadRecordsCompanion toCompanion(bool nullToAbsent) {
    return ReadRecordsCompanion(
      owner: Value(owner),
      uuid: Value(uuid),
      id: Value(id),
      bookId: Value(bookId),
      startAtMicros: startAtMicros == null && nullToAbsent
          ? const Value.absent()
          : Value(startAtMicros),
      endAtMicros: endAtMicros == null && nullToAbsent
          ? const Value.absent()
          : Value(endAtMicros),
      statisticDate: statisticDate == null && nullToAbsent
          ? const Value.absent()
          : Value(statisticDate),
      dailyDurationMicros: dailyDurationMicros == null && nullToAbsent
          ? const Value.absent()
          : Value(dailyDurationMicros),
      startReason: Value(startReason),
      startPosition: Value(startPosition),
      startPositionName: startPositionName == null && nullToAbsent
          ? const Value.absent()
          : Value(startPositionName),
      endReason: Value(endReason),
      endPosition: Value(endPosition),
      endPositionName: endPositionName == null && nullToAbsent
          ? const Value.absent()
          : Value(endPositionName),
      device: device == null && nullToAbsent
          ? const Value.absent()
          : Value(device),
      countType: Value(countType),
      readCount: Value(readCount),
      syncState: Value(syncState),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ReadRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadRecord(
      owner: serializer.fromJson<String>(json['owner']),
      uuid: serializer.fromJson<String>(json['uuid']),
      id: serializer.fromJson<int>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      startAtMicros: serializer.fromJson<int?>(json['startAtMicros']),
      endAtMicros: serializer.fromJson<int?>(json['endAtMicros']),
      statisticDate: serializer.fromJson<String?>(json['statisticDate']),
      dailyDurationMicros: serializer.fromJson<int?>(
        json['dailyDurationMicros'],
      ),
      startReason: serializer.fromJson<String>(json['startReason']),
      startPosition: serializer.fromJson<String>(json['startPosition']),
      startPositionName: serializer.fromJson<String?>(
        json['startPositionName'],
      ),
      endReason: serializer.fromJson<String>(json['endReason']),
      endPosition: serializer.fromJson<String>(json['endPosition']),
      endPositionName: serializer.fromJson<String?>(json['endPositionName']),
      device: serializer.fromJson<String?>(json['device']),
      countType: $ReadRecordsTable.$convertercountType.fromJson(
        serializer.fromJson<String>(json['countType']),
      ),
      readCount: serializer.fromJson<int>(json['readCount']),
      syncState: serializer.fromJson<int>(json['syncState']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'owner': serializer.toJson<String>(owner),
      'uuid': serializer.toJson<String>(uuid),
      'id': serializer.toJson<int>(id),
      'bookId': serializer.toJson<String>(bookId),
      'startAtMicros': serializer.toJson<int?>(startAtMicros),
      'endAtMicros': serializer.toJson<int?>(endAtMicros),
      'statisticDate': serializer.toJson<String?>(statisticDate),
      'dailyDurationMicros': serializer.toJson<int?>(dailyDurationMicros),
      'startReason': serializer.toJson<String>(startReason),
      'startPosition': serializer.toJson<String>(startPosition),
      'startPositionName': serializer.toJson<String?>(startPositionName),
      'endReason': serializer.toJson<String>(endReason),
      'endPosition': serializer.toJson<String>(endPosition),
      'endPositionName': serializer.toJson<String?>(endPositionName),
      'device': serializer.toJson<String?>(device),
      'countType': serializer.toJson<String>(
        $ReadRecordsTable.$convertercountType.toJson(countType),
      ),
      'readCount': serializer.toJson<int>(readCount),
      'syncState': serializer.toJson<int>(syncState),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ReadRecord copyWith({
    String? owner,
    String? uuid,
    int? id,
    String? bookId,
    Value<int?> startAtMicros = const Value.absent(),
    Value<int?> endAtMicros = const Value.absent(),
    Value<String?> statisticDate = const Value.absent(),
    Value<int?> dailyDurationMicros = const Value.absent(),
    String? startReason,
    String? startPosition,
    Value<String?> startPositionName = const Value.absent(),
    String? endReason,
    String? endPosition,
    Value<String?> endPositionName = const Value.absent(),
    Value<String?> device = const Value.absent(),
    ReadCountType? countType,
    int? readCount,
    int? syncState,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ReadRecord(
    owner: owner ?? this.owner,
    uuid: uuid ?? this.uuid,
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    startAtMicros: startAtMicros.present
        ? startAtMicros.value
        : this.startAtMicros,
    endAtMicros: endAtMicros.present ? endAtMicros.value : this.endAtMicros,
    statisticDate: statisticDate.present
        ? statisticDate.value
        : this.statisticDate,
    dailyDurationMicros: dailyDurationMicros.present
        ? dailyDurationMicros.value
        : this.dailyDurationMicros,
    startReason: startReason ?? this.startReason,
    startPosition: startPosition ?? this.startPosition,
    startPositionName: startPositionName.present
        ? startPositionName.value
        : this.startPositionName,
    endReason: endReason ?? this.endReason,
    endPosition: endPosition ?? this.endPosition,
    endPositionName: endPositionName.present
        ? endPositionName.value
        : this.endPositionName,
    device: device.present ? device.value : this.device,
    countType: countType ?? this.countType,
    readCount: readCount ?? this.readCount,
    syncState: syncState ?? this.syncState,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ReadRecord copyWithCompanion(ReadRecordsCompanion data) {
    return ReadRecord(
      owner: data.owner.present ? data.owner.value : this.owner,
      uuid: data.uuid.present ? data.uuid.value : this.uuid,
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      startAtMicros: data.startAtMicros.present
          ? data.startAtMicros.value
          : this.startAtMicros,
      endAtMicros: data.endAtMicros.present
          ? data.endAtMicros.value
          : this.endAtMicros,
      statisticDate: data.statisticDate.present
          ? data.statisticDate.value
          : this.statisticDate,
      dailyDurationMicros: data.dailyDurationMicros.present
          ? data.dailyDurationMicros.value
          : this.dailyDurationMicros,
      startReason: data.startReason.present
          ? data.startReason.value
          : this.startReason,
      startPosition: data.startPosition.present
          ? data.startPosition.value
          : this.startPosition,
      startPositionName: data.startPositionName.present
          ? data.startPositionName.value
          : this.startPositionName,
      endReason: data.endReason.present ? data.endReason.value : this.endReason,
      endPosition: data.endPosition.present
          ? data.endPosition.value
          : this.endPosition,
      endPositionName: data.endPositionName.present
          ? data.endPositionName.value
          : this.endPositionName,
      device: data.device.present ? data.device.value : this.device,
      countType: data.countType.present ? data.countType.value : this.countType,
      readCount: data.readCount.present ? data.readCount.value : this.readCount,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadRecord(')
          ..write('owner: $owner, ')
          ..write('uuid: $uuid, ')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('startAtMicros: $startAtMicros, ')
          ..write('endAtMicros: $endAtMicros, ')
          ..write('statisticDate: $statisticDate, ')
          ..write('dailyDurationMicros: $dailyDurationMicros, ')
          ..write('startReason: $startReason, ')
          ..write('startPosition: $startPosition, ')
          ..write('startPositionName: $startPositionName, ')
          ..write('endReason: $endReason, ')
          ..write('endPosition: $endPosition, ')
          ..write('endPositionName: $endPositionName, ')
          ..write('device: $device, ')
          ..write('countType: $countType, ')
          ..write('readCount: $readCount, ')
          ..write('syncState: $syncState, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    owner,
    uuid,
    id,
    bookId,
    startAtMicros,
    endAtMicros,
    statisticDate,
    dailyDurationMicros,
    startReason,
    startPosition,
    startPositionName,
    endReason,
    endPosition,
    endPositionName,
    device,
    countType,
    readCount,
    syncState,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadRecord &&
          other.owner == this.owner &&
          other.uuid == this.uuid &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.startAtMicros == this.startAtMicros &&
          other.endAtMicros == this.endAtMicros &&
          other.statisticDate == this.statisticDate &&
          other.dailyDurationMicros == this.dailyDurationMicros &&
          other.startReason == this.startReason &&
          other.startPosition == this.startPosition &&
          other.startPositionName == this.startPositionName &&
          other.endReason == this.endReason &&
          other.endPosition == this.endPosition &&
          other.endPositionName == this.endPositionName &&
          other.device == this.device &&
          other.countType == this.countType &&
          other.readCount == this.readCount &&
          other.syncState == this.syncState &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ReadRecordsCompanion extends UpdateCompanion<ReadRecord> {
  final Value<String> owner;
  final Value<String> uuid;
  final Value<int> id;
  final Value<String> bookId;
  final Value<int?> startAtMicros;
  final Value<int?> endAtMicros;
  final Value<String?> statisticDate;
  final Value<int?> dailyDurationMicros;
  final Value<String> startReason;
  final Value<String> startPosition;
  final Value<String?> startPositionName;
  final Value<String> endReason;
  final Value<String> endPosition;
  final Value<String?> endPositionName;
  final Value<String?> device;
  final Value<ReadCountType> countType;
  final Value<int> readCount;
  final Value<int> syncState;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const ReadRecordsCompanion({
    this.owner = const Value.absent(),
    this.uuid = const Value.absent(),
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.startAtMicros = const Value.absent(),
    this.endAtMicros = const Value.absent(),
    this.statisticDate = const Value.absent(),
    this.dailyDurationMicros = const Value.absent(),
    this.startReason = const Value.absent(),
    this.startPosition = const Value.absent(),
    this.startPositionName = const Value.absent(),
    this.endReason = const Value.absent(),
    this.endPosition = const Value.absent(),
    this.endPositionName = const Value.absent(),
    this.device = const Value.absent(),
    this.countType = const Value.absent(),
    this.readCount = const Value.absent(),
    this.syncState = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ReadRecordsCompanion.insert({
    this.owner = const Value.absent(),
    this.uuid = const Value.absent(),
    this.id = const Value.absent(),
    required String bookId,
    this.startAtMicros = const Value.absent(),
    this.endAtMicros = const Value.absent(),
    this.statisticDate = const Value.absent(),
    this.dailyDurationMicros = const Value.absent(),
    required String startReason,
    required String startPosition,
    this.startPositionName = const Value.absent(),
    required String endReason,
    required String endPosition,
    this.endPositionName = const Value.absent(),
    this.device = const Value.absent(),
    this.countType = const Value.absent(),
    this.readCount = const Value.absent(),
    this.syncState = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : bookId = Value(bookId),
       startReason = Value(startReason),
       startPosition = Value(startPosition),
       endReason = Value(endReason),
       endPosition = Value(endPosition);
  static Insertable<ReadRecord> custom({
    Expression<String>? owner,
    Expression<String>? uuid,
    Expression<int>? id,
    Expression<String>? bookId,
    Expression<int>? startAtMicros,
    Expression<int>? endAtMicros,
    Expression<String>? statisticDate,
    Expression<int>? dailyDurationMicros,
    Expression<String>? startReason,
    Expression<String>? startPosition,
    Expression<String>? startPositionName,
    Expression<String>? endReason,
    Expression<String>? endPosition,
    Expression<String>? endPositionName,
    Expression<String>? device,
    Expression<String>? countType,
    Expression<int>? readCount,
    Expression<int>? syncState,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (owner != null) 'owner': owner,
      if (uuid != null) 'uuid': uuid,
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (startAtMicros != null) 'start_at_micros': startAtMicros,
      if (endAtMicros != null) 'end_at_micros': endAtMicros,
      if (statisticDate != null) 'statistic_date': statisticDate,
      if (dailyDurationMicros != null)
        'daily_duration_micros': dailyDurationMicros,
      if (startReason != null) 'start_reason': startReason,
      if (startPosition != null) 'start_position': startPosition,
      if (startPositionName != null) 'start_position_name': startPositionName,
      if (endReason != null) 'end_reason': endReason,
      if (endPosition != null) 'end_position': endPosition,
      if (endPositionName != null) 'end_position_name': endPositionName,
      if (device != null) 'device': device,
      if (countType != null) 'count_type': countType,
      if (readCount != null) 'read_count': readCount,
      if (syncState != null) 'sync_state': syncState,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ReadRecordsCompanion copyWith({
    Value<String>? owner,
    Value<String>? uuid,
    Value<int>? id,
    Value<String>? bookId,
    Value<int?>? startAtMicros,
    Value<int?>? endAtMicros,
    Value<String?>? statisticDate,
    Value<int?>? dailyDurationMicros,
    Value<String>? startReason,
    Value<String>? startPosition,
    Value<String?>? startPositionName,
    Value<String>? endReason,
    Value<String>? endPosition,
    Value<String?>? endPositionName,
    Value<String?>? device,
    Value<ReadCountType>? countType,
    Value<int>? readCount,
    Value<int>? syncState,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return ReadRecordsCompanion(
      owner: owner ?? this.owner,
      uuid: uuid ?? this.uuid,
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      startAtMicros: startAtMicros ?? this.startAtMicros,
      endAtMicros: endAtMicros ?? this.endAtMicros,
      statisticDate: statisticDate ?? this.statisticDate,
      dailyDurationMicros: dailyDurationMicros ?? this.dailyDurationMicros,
      startReason: startReason ?? this.startReason,
      startPosition: startPosition ?? this.startPosition,
      startPositionName: startPositionName ?? this.startPositionName,
      endReason: endReason ?? this.endReason,
      endPosition: endPosition ?? this.endPosition,
      endPositionName: endPositionName ?? this.endPositionName,
      device: device ?? this.device,
      countType: countType ?? this.countType,
      readCount: readCount ?? this.readCount,
      syncState: syncState ?? this.syncState,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (owner.present) {
      map['owner'] = Variable<String>(owner.value);
    }
    if (uuid.present) {
      map['uuid'] = Variable<String>(uuid.value);
    }
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (startAtMicros.present) {
      map['start_at_micros'] = Variable<int>(startAtMicros.value);
    }
    if (endAtMicros.present) {
      map['end_at_micros'] = Variable<int>(endAtMicros.value);
    }
    if (statisticDate.present) {
      map['statistic_date'] = Variable<String>(statisticDate.value);
    }
    if (dailyDurationMicros.present) {
      map['daily_duration_micros'] = Variable<int>(dailyDurationMicros.value);
    }
    if (startReason.present) {
      map['start_reason'] = Variable<String>(startReason.value);
    }
    if (startPosition.present) {
      map['start_position'] = Variable<String>(startPosition.value);
    }
    if (startPositionName.present) {
      map['start_position_name'] = Variable<String>(startPositionName.value);
    }
    if (endReason.present) {
      map['end_reason'] = Variable<String>(endReason.value);
    }
    if (endPosition.present) {
      map['end_position'] = Variable<String>(endPosition.value);
    }
    if (endPositionName.present) {
      map['end_position_name'] = Variable<String>(endPositionName.value);
    }
    if (device.present) {
      map['device'] = Variable<String>(device.value);
    }
    if (countType.present) {
      map['count_type'] = Variable<String>(
        $ReadRecordsTable.$convertercountType.toSql(countType.value),
      );
    }
    if (readCount.present) {
      map['read_count'] = Variable<int>(readCount.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<int>(syncState.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadRecordsCompanion(')
          ..write('owner: $owner, ')
          ..write('uuid: $uuid, ')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('startAtMicros: $startAtMicros, ')
          ..write('endAtMicros: $endAtMicros, ')
          ..write('statisticDate: $statisticDate, ')
          ..write('dailyDurationMicros: $dailyDurationMicros, ')
          ..write('startReason: $startReason, ')
          ..write('startPosition: $startPosition, ')
          ..write('startPositionName: $startPositionName, ')
          ..write('endReason: $endReason, ')
          ..write('endPosition: $endPosition, ')
          ..write('endPositionName: $endPositionName, ')
          ..write('device: $device, ')
          ..write('countType: $countType, ')
          ..write('readCount: $readCount, ')
          ..write('syncState: $syncState, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $ReadBookmarksTable extends ReadBookmarks
    with TableInfo<$ReadBookmarksTable, ReadBookmark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadBookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerMeta = const VerificationMeta('owner');
  @override
  late final GeneratedColumn<String> owner = GeneratedColumn<String>(
    'owner',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _uuidMeta = const VerificationMeta('uuid');
  @override
  late final GeneratedColumn<String> uuid = GeneratedColumn<String>(
    'uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: const Uuid().v4,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('highlight'),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionNameMeta = const VerificationMeta(
    'positionName',
  );
  @override
  late final GeneratedColumn<String> positionName = GeneratedColumn<String>(
    'position_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _locatorMeta = const VerificationMeta(
    'locator',
  );
  @override
  late final GeneratedColumn<String> locator = GeneratedColumn<String>(
    'locator',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<int> syncState = GeneratedColumn<int>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    owner,
    uuid,
    kind,
    id,
    bookId,
    content,
    position,
    positionName,
    locator,
    syncState,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'read_bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReadBookmark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner')) {
      context.handle(
        _ownerMeta,
        owner.isAcceptableOrUnknown(data['owner']!, _ownerMeta),
      );
    }
    if (data.containsKey('uuid')) {
      context.handle(
        _uuidMeta,
        uuid.isAcceptableOrUnknown(data['uuid']!, _uuidMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('position_name')) {
      context.handle(
        _positionNameMeta,
        positionName.isAcceptableOrUnknown(
          data['position_name']!,
          _positionNameMeta,
        ),
      );
    }
    if (data.containsKey('locator')) {
      context.handle(
        _locatorMeta,
        locator.isAcceptableOrUnknown(data['locator']!, _locatorMeta),
      );
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {owner, uuid},
  ];
  @override
  ReadBookmark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadBookmark(
      owner: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner'],
      )!,
      uuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uuid'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      positionName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}position_name'],
      ),
      locator: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locator'],
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_state'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ReadBookmarksTable createAlias(String alias) {
    return $ReadBookmarksTable(attachedDatabase, alias);
  }
}

class ReadBookmark extends DataClass implements Insertable<ReadBookmark> {
  final String owner;
  final String uuid;
  final String kind;

  /// 主键，自增
  final int id;

  /// 图书 ID
  final String bookId;

  /// 书签文本
  final String content;

  /// 位置（章节索引）
  final int position;

  /// 位置名称
  final String? positionName;

  /// 定位信息（Locator JSON，用于精确定位文本位置）
  final String? locator;

  /// 同步状态：0 待上传，1 已确认，-1 等待备份对账
  final int syncState;

  /// 创建时间
  final DateTime createdAt;

  /// 修改时间
  final DateTime updatedAt;
  const ReadBookmark({
    required this.owner,
    required this.uuid,
    required this.kind,
    required this.id,
    required this.bookId,
    required this.content,
    required this.position,
    this.positionName,
    this.locator,
    required this.syncState,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner'] = Variable<String>(owner);
    map['uuid'] = Variable<String>(uuid);
    map['kind'] = Variable<String>(kind);
    map['id'] = Variable<int>(id);
    map['book_id'] = Variable<String>(bookId);
    map['content'] = Variable<String>(content);
    map['position'] = Variable<int>(position);
    if (!nullToAbsent || positionName != null) {
      map['position_name'] = Variable<String>(positionName);
    }
    if (!nullToAbsent || locator != null) {
      map['locator'] = Variable<String>(locator);
    }
    map['sync_state'] = Variable<int>(syncState);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ReadBookmarksCompanion toCompanion(bool nullToAbsent) {
    return ReadBookmarksCompanion(
      owner: Value(owner),
      uuid: Value(uuid),
      kind: Value(kind),
      id: Value(id),
      bookId: Value(bookId),
      content: Value(content),
      position: Value(position),
      positionName: positionName == null && nullToAbsent
          ? const Value.absent()
          : Value(positionName),
      locator: locator == null && nullToAbsent
          ? const Value.absent()
          : Value(locator),
      syncState: Value(syncState),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ReadBookmark.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadBookmark(
      owner: serializer.fromJson<String>(json['owner']),
      uuid: serializer.fromJson<String>(json['uuid']),
      kind: serializer.fromJson<String>(json['kind']),
      id: serializer.fromJson<int>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      content: serializer.fromJson<String>(json['content']),
      position: serializer.fromJson<int>(json['position']),
      positionName: serializer.fromJson<String?>(json['positionName']),
      locator: serializer.fromJson<String?>(json['locator']),
      syncState: serializer.fromJson<int>(json['syncState']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'owner': serializer.toJson<String>(owner),
      'uuid': serializer.toJson<String>(uuid),
      'kind': serializer.toJson<String>(kind),
      'id': serializer.toJson<int>(id),
      'bookId': serializer.toJson<String>(bookId),
      'content': serializer.toJson<String>(content),
      'position': serializer.toJson<int>(position),
      'positionName': serializer.toJson<String?>(positionName),
      'locator': serializer.toJson<String?>(locator),
      'syncState': serializer.toJson<int>(syncState),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ReadBookmark copyWith({
    String? owner,
    String? uuid,
    String? kind,
    int? id,
    String? bookId,
    String? content,
    int? position,
    Value<String?> positionName = const Value.absent(),
    Value<String?> locator = const Value.absent(),
    int? syncState,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ReadBookmark(
    owner: owner ?? this.owner,
    uuid: uuid ?? this.uuid,
    kind: kind ?? this.kind,
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    content: content ?? this.content,
    position: position ?? this.position,
    positionName: positionName.present ? positionName.value : this.positionName,
    locator: locator.present ? locator.value : this.locator,
    syncState: syncState ?? this.syncState,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ReadBookmark copyWithCompanion(ReadBookmarksCompanion data) {
    return ReadBookmark(
      owner: data.owner.present ? data.owner.value : this.owner,
      uuid: data.uuid.present ? data.uuid.value : this.uuid,
      kind: data.kind.present ? data.kind.value : this.kind,
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      content: data.content.present ? data.content.value : this.content,
      position: data.position.present ? data.position.value : this.position,
      positionName: data.positionName.present
          ? data.positionName.value
          : this.positionName,
      locator: data.locator.present ? data.locator.value : this.locator,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadBookmark(')
          ..write('owner: $owner, ')
          ..write('uuid: $uuid, ')
          ..write('kind: $kind, ')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('content: $content, ')
          ..write('position: $position, ')
          ..write('positionName: $positionName, ')
          ..write('locator: $locator, ')
          ..write('syncState: $syncState, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    owner,
    uuid,
    kind,
    id,
    bookId,
    content,
    position,
    positionName,
    locator,
    syncState,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadBookmark &&
          other.owner == this.owner &&
          other.uuid == this.uuid &&
          other.kind == this.kind &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.content == this.content &&
          other.position == this.position &&
          other.positionName == this.positionName &&
          other.locator == this.locator &&
          other.syncState == this.syncState &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ReadBookmarksCompanion extends UpdateCompanion<ReadBookmark> {
  final Value<String> owner;
  final Value<String> uuid;
  final Value<String> kind;
  final Value<int> id;
  final Value<String> bookId;
  final Value<String> content;
  final Value<int> position;
  final Value<String?> positionName;
  final Value<String?> locator;
  final Value<int> syncState;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const ReadBookmarksCompanion({
    this.owner = const Value.absent(),
    this.uuid = const Value.absent(),
    this.kind = const Value.absent(),
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.content = const Value.absent(),
    this.position = const Value.absent(),
    this.positionName = const Value.absent(),
    this.locator = const Value.absent(),
    this.syncState = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ReadBookmarksCompanion.insert({
    this.owner = const Value.absent(),
    this.uuid = const Value.absent(),
    this.kind = const Value.absent(),
    this.id = const Value.absent(),
    required String bookId,
    required String content,
    required int position,
    this.positionName = const Value.absent(),
    this.locator = const Value.absent(),
    this.syncState = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : bookId = Value(bookId),
       content = Value(content),
       position = Value(position);
  static Insertable<ReadBookmark> custom({
    Expression<String>? owner,
    Expression<String>? uuid,
    Expression<String>? kind,
    Expression<int>? id,
    Expression<String>? bookId,
    Expression<String>? content,
    Expression<int>? position,
    Expression<String>? positionName,
    Expression<String>? locator,
    Expression<int>? syncState,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (owner != null) 'owner': owner,
      if (uuid != null) 'uuid': uuid,
      if (kind != null) 'kind': kind,
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (content != null) 'content': content,
      if (position != null) 'position': position,
      if (positionName != null) 'position_name': positionName,
      if (locator != null) 'locator': locator,
      if (syncState != null) 'sync_state': syncState,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ReadBookmarksCompanion copyWith({
    Value<String>? owner,
    Value<String>? uuid,
    Value<String>? kind,
    Value<int>? id,
    Value<String>? bookId,
    Value<String>? content,
    Value<int>? position,
    Value<String?>? positionName,
    Value<String?>? locator,
    Value<int>? syncState,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return ReadBookmarksCompanion(
      owner: owner ?? this.owner,
      uuid: uuid ?? this.uuid,
      kind: kind ?? this.kind,
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      content: content ?? this.content,
      position: position ?? this.position,
      positionName: positionName ?? this.positionName,
      locator: locator ?? this.locator,
      syncState: syncState ?? this.syncState,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (owner.present) {
      map['owner'] = Variable<String>(owner.value);
    }
    if (uuid.present) {
      map['uuid'] = Variable<String>(uuid.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (positionName.present) {
      map['position_name'] = Variable<String>(positionName.value);
    }
    if (locator.present) {
      map['locator'] = Variable<String>(locator.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<int>(syncState.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadBookmarksCompanion(')
          ..write('owner: $owner, ')
          ..write('uuid: $uuid, ')
          ..write('kind: $kind, ')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('content: $content, ')
          ..write('position: $position, ')
          ..write('positionName: $positionName, ')
          ..write('locator: $locator, ')
          ..write('syncState: $syncState, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $BookInfosTable extends BookInfos
    with TableInfo<$BookInfosTable, BookInfo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BookInfosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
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
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
    'author',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mediaTypeMeta = const VerificationMeta(
    'mediaType',
  );
  @override
  late final GeneratedColumn<String> mediaType = GeneratedColumn<String>(
    'media_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    name,
    author,
    mediaType,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'book_infos';
  @override
  VerificationContext validateIntegrity(
    Insertable<BookInfo> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('author')) {
      context.handle(
        _authorMeta,
        author.isAcceptableOrUnknown(data['author']!, _authorMeta),
      );
    }
    if (data.containsKey('media_type')) {
      context.handle(
        _mediaTypeMeta,
        mediaType.isAcceptableOrUnknown(data['media_type']!, _mediaTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaTypeMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BookInfo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookInfo(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      author: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author'],
      ),
      mediaType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_type'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BookInfosTable createAlias(String alias) {
    return $BookInfosTable(attachedDatabase, alias);
  }
}

class BookInfo extends DataClass implements Insertable<BookInfo> {
  /// 主键，自增
  final int id;

  /// 图书 ID
  final String bookId;

  /// 书名
  final String name;

  /// 作者
  final String? author;

  /// 媒体类型
  final String mediaType;

  /// 创建时间
  final DateTime createdAt;

  /// 修改时间
  final DateTime updatedAt;
  const BookInfo({
    required this.id,
    required this.bookId,
    required this.name,
    this.author,
    required this.mediaType,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['book_id'] = Variable<String>(bookId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || author != null) {
      map['author'] = Variable<String>(author);
    }
    map['media_type'] = Variable<String>(mediaType);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  BookInfosCompanion toCompanion(bool nullToAbsent) {
    return BookInfosCompanion(
      id: Value(id),
      bookId: Value(bookId),
      name: Value(name),
      author: author == null && nullToAbsent
          ? const Value.absent()
          : Value(author),
      mediaType: Value(mediaType),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory BookInfo.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookInfo(
      id: serializer.fromJson<int>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      name: serializer.fromJson<String>(json['name']),
      author: serializer.fromJson<String?>(json['author']),
      mediaType: serializer.fromJson<String>(json['mediaType']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'bookId': serializer.toJson<String>(bookId),
      'name': serializer.toJson<String>(name),
      'author': serializer.toJson<String?>(author),
      'mediaType': serializer.toJson<String>(mediaType),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  BookInfo copyWith({
    int? id,
    String? bookId,
    String? name,
    Value<String?> author = const Value.absent(),
    String? mediaType,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => BookInfo(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    name: name ?? this.name,
    author: author.present ? author.value : this.author,
    mediaType: mediaType ?? this.mediaType,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BookInfo copyWithCompanion(BookInfosCompanion data) {
    return BookInfo(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      name: data.name.present ? data.name.value : this.name,
      author: data.author.present ? data.author.value : this.author,
      mediaType: data.mediaType.present ? data.mediaType.value : this.mediaType,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookInfo(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('name: $name, ')
          ..write('author: $author, ')
          ..write('mediaType: $mediaType, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, bookId, name, author, mediaType, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookInfo &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.name == this.name &&
          other.author == this.author &&
          other.mediaType == this.mediaType &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class BookInfosCompanion extends UpdateCompanion<BookInfo> {
  final Value<int> id;
  final Value<String> bookId;
  final Value<String> name;
  final Value<String?> author;
  final Value<String> mediaType;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const BookInfosCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.name = const Value.absent(),
    this.author = const Value.absent(),
    this.mediaType = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  BookInfosCompanion.insert({
    this.id = const Value.absent(),
    required String bookId,
    required String name,
    this.author = const Value.absent(),
    required String mediaType,
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : bookId = Value(bookId),
       name = Value(name),
       mediaType = Value(mediaType);
  static Insertable<BookInfo> custom({
    Expression<int>? id,
    Expression<String>? bookId,
    Expression<String>? name,
    Expression<String>? author,
    Expression<String>? mediaType,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (name != null) 'name': name,
      if (author != null) 'author': author,
      if (mediaType != null) 'media_type': mediaType,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  BookInfosCompanion copyWith({
    Value<int>? id,
    Value<String>? bookId,
    Value<String>? name,
    Value<String?>? author,
    Value<String>? mediaType,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return BookInfosCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      name: name ?? this.name,
      author: author ?? this.author,
      mediaType: mediaType ?? this.mediaType,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (mediaType.present) {
      map['media_type'] = Variable<String>(mediaType.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookInfosCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('name: $name, ')
          ..write('author: $author, ')
          ..write('mediaType: $mediaType, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$DriftDB extends GeneratedDatabase {
  _$DriftDB(QueryExecutor e) : super(e);
  late final $ReadRecordsTable readRecords = $ReadRecordsTable(this);
  late final $ReadBookmarksTable readBookmarks = $ReadBookmarksTable(this);
  late final $BookInfosTable bookInfos = $BookInfosTable(this);
  late final ReadRecordDao readRecordDao = ReadRecordDao(this as DriftDB);
  late final ReadBookmarkDao readBookmarkDao = ReadBookmarkDao(this as DriftDB);
  late final BookInfoDao bookInfoDao = BookInfoDao(this as DriftDB);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    readRecords,
    readBookmarks,
    bookInfos,
  ];
}
