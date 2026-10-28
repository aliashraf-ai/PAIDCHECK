// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $ScreenshotChecksTable extends ScreenshotChecks
    with TableInfo<$ScreenshotChecksTable, ScreenshotCheckRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScreenshotChecksTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _parentCheckIdMeta = const VerificationMeta(
    'parentCheckId',
  );
  @override
  late final GeneratedColumn<int> parentCheckId = GeneratedColumn<int>(
    'parent_check_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES screenshot_checks (id)',
    ),
  );
  static const VerificationMeta _countedMeta = const VerificationMeta(
    'counted',
  );
  @override
  late final GeneratedColumn<bool> counted = GeneratedColumn<bool>(
    'counted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("counted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _imageSha256Meta = const VerificationMeta(
    'imageSha256',
  );
  @override
  late final GeneratedColumn<String> imageSha256 = GeneratedColumn<String>(
    'image_sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receiptNetworkMeta = const VerificationMeta(
    'receiptNetwork',
  );
  @override
  late final GeneratedColumn<String> receiptNetwork = GeneratedColumn<String>(
    'receipt_network',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _receiptTidMeta = const VerificationMeta(
    'receiptTid',
  );
  @override
  late final GeneratedColumn<String> receiptTid = GeneratedColumn<String>(
    'receipt_tid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _receiptAmountPaisaMeta =
      const VerificationMeta('receiptAmountPaisa');
  @override
  late final GeneratedColumn<int> receiptAmountPaisa = GeneratedColumn<int>(
    'receipt_amount_paisa',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _receiptPayerNameMeta = const VerificationMeta(
    'receiptPayerName',
  );
  @override
  late final GeneratedColumn<String> receiptPayerName = GeneratedColumn<String>(
    'receipt_payer_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _receiptPayerDigitsMeta =
      const VerificationMeta('receiptPayerDigits');
  @override
  late final GeneratedColumn<String> receiptPayerDigits =
      GeneratedColumn<String>(
        'receipt_payer_digits',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _receiptTimeMeta = const VerificationMeta(
    'receiptTime',
  );
  @override
  late final GeneratedColumn<int> receiptTime = GeneratedColumn<int>(
    'receipt_time',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fieldsEditedMeta = const VerificationMeta(
    'fieldsEdited',
  );
  @override
  late final GeneratedColumn<bool> fieldsEdited = GeneratedColumn<bool>(
    'fields_edited',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("fields_edited" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<VerdictCode, String> verdict =
      GeneratedColumn<String>(
        'verdict',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<VerdictCode>($ScreenshotChecksTable.$converterverdict);
  static const VerificationMeta _verdictReasonMeta = const VerificationMeta(
    'verdictReason',
  );
  @override
  late final GeneratedColumn<String> verdictReason = GeneratedColumn<String>(
    'verdict_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _holdDispatchMeta = const VerificationMeta(
    'holdDispatch',
  );
  @override
  late final GeneratedColumn<bool> holdDispatch = GeneratedColumn<bool>(
    'hold_dispatch',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hold_dispatch" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _matchedPaymentIdMeta = const VerificationMeta(
    'matchedPaymentId',
  );
  @override
  late final GeneratedColumn<int> matchedPaymentId = GeneratedColumn<int>(
    'matched_payment_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES ledger_payments (id)',
    ),
  );
  static const VerificationMeta _candidatePaymentIdsMeta =
      const VerificationMeta('candidatePaymentIds');
  @override
  late final GeneratedColumn<String> candidatePaymentIds =
      GeneratedColumn<String>(
        'candidate_payment_ids',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  late final GeneratedColumnWithTypeConverter<CheckStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(CheckStatus.open.name),
      ).withConverter<CheckStatus>($ScreenshotChecksTable.$converterstatus);
  static const VerificationMeta _orderNoteMeta = const VerificationMeta(
    'orderNote',
  );
  @override
  late final GeneratedColumn<String> orderNote = GeneratedColumn<String>(
    'order_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastEvaluatedAtMeta = const VerificationMeta(
    'lastEvaluatedAt',
  );
  @override
  late final GeneratedColumn<int> lastEvaluatedAt = GeneratedColumn<int>(
    'last_evaluated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    parentCheckId,
    counted,
    imageSha256,
    receiptNetwork,
    receiptTid,
    receiptAmountPaisa,
    receiptPayerName,
    receiptPayerDigits,
    receiptTime,
    fieldsEdited,
    verdict,
    verdictReason,
    holdDispatch,
    matchedPaymentId,
    candidatePaymentIds,
    status,
    orderNote,
    lastEvaluatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'screenshot_checks';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScreenshotCheckRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('parent_check_id')) {
      context.handle(
        _parentCheckIdMeta,
        parentCheckId.isAcceptableOrUnknown(
          data['parent_check_id']!,
          _parentCheckIdMeta,
        ),
      );
    }
    if (data.containsKey('counted')) {
      context.handle(
        _countedMeta,
        counted.isAcceptableOrUnknown(data['counted']!, _countedMeta),
      );
    }
    if (data.containsKey('image_sha256')) {
      context.handle(
        _imageSha256Meta,
        imageSha256.isAcceptableOrUnknown(
          data['image_sha256']!,
          _imageSha256Meta,
        ),
      );
    } else if (isInserting) {
      context.missing(_imageSha256Meta);
    }
    if (data.containsKey('receipt_network')) {
      context.handle(
        _receiptNetworkMeta,
        receiptNetwork.isAcceptableOrUnknown(
          data['receipt_network']!,
          _receiptNetworkMeta,
        ),
      );
    }
    if (data.containsKey('receipt_tid')) {
      context.handle(
        _receiptTidMeta,
        receiptTid.isAcceptableOrUnknown(data['receipt_tid']!, _receiptTidMeta),
      );
    }
    if (data.containsKey('receipt_amount_paisa')) {
      context.handle(
        _receiptAmountPaisaMeta,
        receiptAmountPaisa.isAcceptableOrUnknown(
          data['receipt_amount_paisa']!,
          _receiptAmountPaisaMeta,
        ),
      );
    }
    if (data.containsKey('receipt_payer_name')) {
      context.handle(
        _receiptPayerNameMeta,
        receiptPayerName.isAcceptableOrUnknown(
          data['receipt_payer_name']!,
          _receiptPayerNameMeta,
        ),
      );
    }
    if (data.containsKey('receipt_payer_digits')) {
      context.handle(
        _receiptPayerDigitsMeta,
        receiptPayerDigits.isAcceptableOrUnknown(
          data['receipt_payer_digits']!,
          _receiptPayerDigitsMeta,
        ),
      );
    }
    if (data.containsKey('receipt_time')) {
      context.handle(
        _receiptTimeMeta,
        receiptTime.isAcceptableOrUnknown(
          data['receipt_time']!,
          _receiptTimeMeta,
        ),
      );
    }
    if (data.containsKey('fields_edited')) {
      context.handle(
        _fieldsEditedMeta,
        fieldsEdited.isAcceptableOrUnknown(
          data['fields_edited']!,
          _fieldsEditedMeta,
        ),
      );
    }
    if (data.containsKey('verdict_reason')) {
      context.handle(
        _verdictReasonMeta,
        verdictReason.isAcceptableOrUnknown(
          data['verdict_reason']!,
          _verdictReasonMeta,
        ),
      );
    }
    if (data.containsKey('hold_dispatch')) {
      context.handle(
        _holdDispatchMeta,
        holdDispatch.isAcceptableOrUnknown(
          data['hold_dispatch']!,
          _holdDispatchMeta,
        ),
      );
    }
    if (data.containsKey('matched_payment_id')) {
      context.handle(
        _matchedPaymentIdMeta,
        matchedPaymentId.isAcceptableOrUnknown(
          data['matched_payment_id']!,
          _matchedPaymentIdMeta,
        ),
      );
    }
    if (data.containsKey('candidate_payment_ids')) {
      context.handle(
        _candidatePaymentIdsMeta,
        candidatePaymentIds.isAcceptableOrUnknown(
          data['candidate_payment_ids']!,
          _candidatePaymentIdsMeta,
        ),
      );
    }
    if (data.containsKey('order_note')) {
      context.handle(
        _orderNoteMeta,
        orderNote.isAcceptableOrUnknown(data['order_note']!, _orderNoteMeta),
      );
    }
    if (data.containsKey('last_evaluated_at')) {
      context.handle(
        _lastEvaluatedAtMeta,
        lastEvaluatedAt.isAcceptableOrUnknown(
          data['last_evaluated_at']!,
          _lastEvaluatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastEvaluatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScreenshotCheckRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScreenshotCheckRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      parentCheckId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}parent_check_id'],
      ),
      counted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}counted'],
      )!,
      imageSha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_sha256'],
      )!,
      receiptNetwork: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}receipt_network'],
      ),
      receiptTid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}receipt_tid'],
      ),
      receiptAmountPaisa: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}receipt_amount_paisa'],
      ),
      receiptPayerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}receipt_payer_name'],
      ),
      receiptPayerDigits: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}receipt_payer_digits'],
      ),
      receiptTime: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}receipt_time'],
      ),
      fieldsEdited: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}fields_edited'],
      )!,
      verdict: $ScreenshotChecksTable.$converterverdict.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}verdict'],
        )!,
      ),
      verdictReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verdict_reason'],
      ),
      holdDispatch: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hold_dispatch'],
      )!,
      matchedPaymentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}matched_payment_id'],
      ),
      candidatePaymentIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}candidate_payment_ids'],
      ),
      status: $ScreenshotChecksTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      orderNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}order_note'],
      ),
      lastEvaluatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_evaluated_at'],
      )!,
    );
  }

  @override
  $ScreenshotChecksTable createAlias(String alias) {
    return $ScreenshotChecksTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<VerdictCode, String, String> $converterverdict =
      const EnumNameConverter<VerdictCode>(VerdictCode.values);
  static JsonTypeConverter2<CheckStatus, String, String> $converterstatus =
      const EnumNameConverter<CheckStatus>(CheckStatus.values);
}

class ScreenshotCheckRow extends DataClass
    implements Insertable<ScreenshotCheckRow> {
  final int id;
  final int createdAt;

  /// Set when this check was created by editing an earlier one (§8.4).
  final int? parentCheckId;

  /// True if it used a free check (false for Pro and for rechecks).
  final bool counted;
  final String imageSha256;
  final String? receiptNetwork;
  final String? receiptTid;
  final int? receiptAmountPaisa;
  final String? receiptPayerName;
  final String? receiptPayerDigits;
  final int? receiptTime;
  final bool fieldsEdited;
  final VerdictCode verdict;
  final String? verdictReason;
  final bool holdDispatch;
  final int? matchedPaymentId;
  final String? candidatePaymentIds;
  final CheckStatus status;
  final String? orderNote;
  final int lastEvaluatedAt;
  const ScreenshotCheckRow({
    required this.id,
    required this.createdAt,
    this.parentCheckId,
    required this.counted,
    required this.imageSha256,
    this.receiptNetwork,
    this.receiptTid,
    this.receiptAmountPaisa,
    this.receiptPayerName,
    this.receiptPayerDigits,
    this.receiptTime,
    required this.fieldsEdited,
    required this.verdict,
    this.verdictReason,
    required this.holdDispatch,
    this.matchedPaymentId,
    this.candidatePaymentIds,
    required this.status,
    this.orderNote,
    required this.lastEvaluatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || parentCheckId != null) {
      map['parent_check_id'] = Variable<int>(parentCheckId);
    }
    map['counted'] = Variable<bool>(counted);
    map['image_sha256'] = Variable<String>(imageSha256);
    if (!nullToAbsent || receiptNetwork != null) {
      map['receipt_network'] = Variable<String>(receiptNetwork);
    }
    if (!nullToAbsent || receiptTid != null) {
      map['receipt_tid'] = Variable<String>(receiptTid);
    }
    if (!nullToAbsent || receiptAmountPaisa != null) {
      map['receipt_amount_paisa'] = Variable<int>(receiptAmountPaisa);
    }
    if (!nullToAbsent || receiptPayerName != null) {
      map['receipt_payer_name'] = Variable<String>(receiptPayerName);
    }
    if (!nullToAbsent || receiptPayerDigits != null) {
      map['receipt_payer_digits'] = Variable<String>(receiptPayerDigits);
    }
    if (!nullToAbsent || receiptTime != null) {
      map['receipt_time'] = Variable<int>(receiptTime);
    }
    map['fields_edited'] = Variable<bool>(fieldsEdited);
    {
      map['verdict'] = Variable<String>(
        $ScreenshotChecksTable.$converterverdict.toSql(verdict),
      );
    }
    if (!nullToAbsent || verdictReason != null) {
      map['verdict_reason'] = Variable<String>(verdictReason);
    }
    map['hold_dispatch'] = Variable<bool>(holdDispatch);
    if (!nullToAbsent || matchedPaymentId != null) {
      map['matched_payment_id'] = Variable<int>(matchedPaymentId);
    }
    if (!nullToAbsent || candidatePaymentIds != null) {
      map['candidate_payment_ids'] = Variable<String>(candidatePaymentIds);
    }
    {
      map['status'] = Variable<String>(
        $ScreenshotChecksTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || orderNote != null) {
      map['order_note'] = Variable<String>(orderNote);
    }
    map['last_evaluated_at'] = Variable<int>(lastEvaluatedAt);
    return map;
  }

  ScreenshotChecksCompanion toCompanion(bool nullToAbsent) {
    return ScreenshotChecksCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      parentCheckId: parentCheckId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentCheckId),
      counted: Value(counted),
      imageSha256: Value(imageSha256),
      receiptNetwork: receiptNetwork == null && nullToAbsent
          ? const Value.absent()
          : Value(receiptNetwork),
      receiptTid: receiptTid == null && nullToAbsent
          ? const Value.absent()
          : Value(receiptTid),
      receiptAmountPaisa: receiptAmountPaisa == null && nullToAbsent
          ? const Value.absent()
          : Value(receiptAmountPaisa),
      receiptPayerName: receiptPayerName == null && nullToAbsent
          ? const Value.absent()
          : Value(receiptPayerName),
      receiptPayerDigits: receiptPayerDigits == null && nullToAbsent
          ? const Value.absent()
          : Value(receiptPayerDigits),
      receiptTime: receiptTime == null && nullToAbsent
          ? const Value.absent()
          : Value(receiptTime),
      fieldsEdited: Value(fieldsEdited),
      verdict: Value(verdict),
      verdictReason: verdictReason == null && nullToAbsent
          ? const Value.absent()
          : Value(verdictReason),
      holdDispatch: Value(holdDispatch),
      matchedPaymentId: matchedPaymentId == null && nullToAbsent
          ? const Value.absent()
          : Value(matchedPaymentId),
      candidatePaymentIds: candidatePaymentIds == null && nullToAbsent
          ? const Value.absent()
          : Value(candidatePaymentIds),
      status: Value(status),
      orderNote: orderNote == null && nullToAbsent
          ? const Value.absent()
          : Value(orderNote),
      lastEvaluatedAt: Value(lastEvaluatedAt),
    );
  }

  factory ScreenshotCheckRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScreenshotCheckRow(
      id: serializer.fromJson<int>(json['id']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      parentCheckId: serializer.fromJson<int?>(json['parentCheckId']),
      counted: serializer.fromJson<bool>(json['counted']),
      imageSha256: serializer.fromJson<String>(json['imageSha256']),
      receiptNetwork: serializer.fromJson<String?>(json['receiptNetwork']),
      receiptTid: serializer.fromJson<String?>(json['receiptTid']),
      receiptAmountPaisa: serializer.fromJson<int?>(json['receiptAmountPaisa']),
      receiptPayerName: serializer.fromJson<String?>(json['receiptPayerName']),
      receiptPayerDigits: serializer.fromJson<String?>(
        json['receiptPayerDigits'],
      ),
      receiptTime: serializer.fromJson<int?>(json['receiptTime']),
      fieldsEdited: serializer.fromJson<bool>(json['fieldsEdited']),
      verdict: $ScreenshotChecksTable.$converterverdict.fromJson(
        serializer.fromJson<String>(json['verdict']),
      ),
      verdictReason: serializer.fromJson<String?>(json['verdictReason']),
      holdDispatch: serializer.fromJson<bool>(json['holdDispatch']),
      matchedPaymentId: serializer.fromJson<int?>(json['matchedPaymentId']),
      candidatePaymentIds: serializer.fromJson<String?>(
        json['candidatePaymentIds'],
      ),
      status: $ScreenshotChecksTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      orderNote: serializer.fromJson<String?>(json['orderNote']),
      lastEvaluatedAt: serializer.fromJson<int>(json['lastEvaluatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'createdAt': serializer.toJson<int>(createdAt),
      'parentCheckId': serializer.toJson<int?>(parentCheckId),
      'counted': serializer.toJson<bool>(counted),
      'imageSha256': serializer.toJson<String>(imageSha256),
      'receiptNetwork': serializer.toJson<String?>(receiptNetwork),
      'receiptTid': serializer.toJson<String?>(receiptTid),
      'receiptAmountPaisa': serializer.toJson<int?>(receiptAmountPaisa),
      'receiptPayerName': serializer.toJson<String?>(receiptPayerName),
      'receiptPayerDigits': serializer.toJson<String?>(receiptPayerDigits),
      'receiptTime': serializer.toJson<int?>(receiptTime),
      'fieldsEdited': serializer.toJson<bool>(fieldsEdited),
      'verdict': serializer.toJson<String>(
        $ScreenshotChecksTable.$converterverdict.toJson(verdict),
      ),
      'verdictReason': serializer.toJson<String?>(verdictReason),
      'holdDispatch': serializer.toJson<bool>(holdDispatch),
      'matchedPaymentId': serializer.toJson<int?>(matchedPaymentId),
      'candidatePaymentIds': serializer.toJson<String?>(candidatePaymentIds),
      'status': serializer.toJson<String>(
        $ScreenshotChecksTable.$converterstatus.toJson(status),
      ),
      'orderNote': serializer.toJson<String?>(orderNote),
      'lastEvaluatedAt': serializer.toJson<int>(lastEvaluatedAt),
    };
  }

  ScreenshotCheckRow copyWith({
    int? id,
    int? createdAt,
    Value<int?> parentCheckId = const Value.absent(),
    bool? counted,
    String? imageSha256,
    Value<String?> receiptNetwork = const Value.absent(),
    Value<String?> receiptTid = const Value.absent(),
    Value<int?> receiptAmountPaisa = const Value.absent(),
    Value<String?> receiptPayerName = const Value.absent(),
    Value<String?> receiptPayerDigits = const Value.absent(),
    Value<int?> receiptTime = const Value.absent(),
    bool? fieldsEdited,
    VerdictCode? verdict,
    Value<String?> verdictReason = const Value.absent(),
    bool? holdDispatch,
    Value<int?> matchedPaymentId = const Value.absent(),
    Value<String?> candidatePaymentIds = const Value.absent(),
    CheckStatus? status,
    Value<String?> orderNote = const Value.absent(),
    int? lastEvaluatedAt,
  }) => ScreenshotCheckRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    parentCheckId: parentCheckId.present
        ? parentCheckId.value
        : this.parentCheckId,
    counted: counted ?? this.counted,
    imageSha256: imageSha256 ?? this.imageSha256,
    receiptNetwork: receiptNetwork.present
        ? receiptNetwork.value
        : this.receiptNetwork,
    receiptTid: receiptTid.present ? receiptTid.value : this.receiptTid,
    receiptAmountPaisa: receiptAmountPaisa.present
        ? receiptAmountPaisa.value
        : this.receiptAmountPaisa,
    receiptPayerName: receiptPayerName.present
        ? receiptPayerName.value
        : this.receiptPayerName,
    receiptPayerDigits: receiptPayerDigits.present
        ? receiptPayerDigits.value
        : this.receiptPayerDigits,
    receiptTime: receiptTime.present ? receiptTime.value : this.receiptTime,
    fieldsEdited: fieldsEdited ?? this.fieldsEdited,
    verdict: verdict ?? this.verdict,
    verdictReason: verdictReason.present
        ? verdictReason.value
        : this.verdictReason,
    holdDispatch: holdDispatch ?? this.holdDispatch,
    matchedPaymentId: matchedPaymentId.present
        ? matchedPaymentId.value
        : this.matchedPaymentId,
    candidatePaymentIds: candidatePaymentIds.present
        ? candidatePaymentIds.value
        : this.candidatePaymentIds,
    status: status ?? this.status,
    orderNote: orderNote.present ? orderNote.value : this.orderNote,
    lastEvaluatedAt: lastEvaluatedAt ?? this.lastEvaluatedAt,
  );
  ScreenshotCheckRow copyWithCompanion(ScreenshotChecksCompanion data) {
    return ScreenshotCheckRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      parentCheckId: data.parentCheckId.present
          ? data.parentCheckId.value
          : this.parentCheckId,
      counted: data.counted.present ? data.counted.value : this.counted,
      imageSha256: data.imageSha256.present
          ? data.imageSha256.value
          : this.imageSha256,
      receiptNetwork: data.receiptNetwork.present
          ? data.receiptNetwork.value
          : this.receiptNetwork,
      receiptTid: data.receiptTid.present
          ? data.receiptTid.value
          : this.receiptTid,
      receiptAmountPaisa: data.receiptAmountPaisa.present
          ? data.receiptAmountPaisa.value
          : this.receiptAmountPaisa,
      receiptPayerName: data.receiptPayerName.present
          ? data.receiptPayerName.value
          : this.receiptPayerName,
      receiptPayerDigits: data.receiptPayerDigits.present
          ? data.receiptPayerDigits.value
          : this.receiptPayerDigits,
      receiptTime: data.receiptTime.present
          ? data.receiptTime.value
          : this.receiptTime,
      fieldsEdited: data.fieldsEdited.present
          ? data.fieldsEdited.value
          : this.fieldsEdited,
      verdict: data.verdict.present ? data.verdict.value : this.verdict,
      verdictReason: data.verdictReason.present
          ? data.verdictReason.value
          : this.verdictReason,
      holdDispatch: data.holdDispatch.present
          ? data.holdDispatch.value
          : this.holdDispatch,
      matchedPaymentId: data.matchedPaymentId.present
          ? data.matchedPaymentId.value
          : this.matchedPaymentId,
      candidatePaymentIds: data.candidatePaymentIds.present
          ? data.candidatePaymentIds.value
          : this.candidatePaymentIds,
      status: data.status.present ? data.status.value : this.status,
      orderNote: data.orderNote.present ? data.orderNote.value : this.orderNote,
      lastEvaluatedAt: data.lastEvaluatedAt.present
          ? data.lastEvaluatedAt.value
          : this.lastEvaluatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScreenshotCheckRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('parentCheckId: $parentCheckId, ')
          ..write('counted: $counted, ')
          ..write('imageSha256: $imageSha256, ')
          ..write('receiptNetwork: $receiptNetwork, ')
          ..write('receiptTid: $receiptTid, ')
          ..write('receiptAmountPaisa: $receiptAmountPaisa, ')
          ..write('receiptPayerName: $receiptPayerName, ')
          ..write('receiptPayerDigits: $receiptPayerDigits, ')
          ..write('receiptTime: $receiptTime, ')
          ..write('fieldsEdited: $fieldsEdited, ')
          ..write('verdict: $verdict, ')
          ..write('verdictReason: $verdictReason, ')
          ..write('holdDispatch: $holdDispatch, ')
          ..write('matchedPaymentId: $matchedPaymentId, ')
          ..write('candidatePaymentIds: $candidatePaymentIds, ')
          ..write('status: $status, ')
          ..write('orderNote: $orderNote, ')
          ..write('lastEvaluatedAt: $lastEvaluatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    parentCheckId,
    counted,
    imageSha256,
    receiptNetwork,
    receiptTid,
    receiptAmountPaisa,
    receiptPayerName,
    receiptPayerDigits,
    receiptTime,
    fieldsEdited,
    verdict,
    verdictReason,
    holdDispatch,
    matchedPaymentId,
    candidatePaymentIds,
    status,
    orderNote,
    lastEvaluatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScreenshotCheckRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.parentCheckId == this.parentCheckId &&
          other.counted == this.counted &&
          other.imageSha256 == this.imageSha256 &&
          other.receiptNetwork == this.receiptNetwork &&
          other.receiptTid == this.receiptTid &&
          other.receiptAmountPaisa == this.receiptAmountPaisa &&
          other.receiptPayerName == this.receiptPayerName &&
          other.receiptPayerDigits == this.receiptPayerDigits &&
          other.receiptTime == this.receiptTime &&
          other.fieldsEdited == this.fieldsEdited &&
          other.verdict == this.verdict &&
          other.verdictReason == this.verdictReason &&
          other.holdDispatch == this.holdDispatch &&
          other.matchedPaymentId == this.matchedPaymentId &&
          other.candidatePaymentIds == this.candidatePaymentIds &&
          other.status == this.status &&
          other.orderNote == this.orderNote &&
          other.lastEvaluatedAt == this.lastEvaluatedAt);
}

class ScreenshotChecksCompanion extends UpdateCompanion<ScreenshotCheckRow> {
  final Value<int> id;
  final Value<int> createdAt;
  final Value<int?> parentCheckId;
  final Value<bool> counted;
  final Value<String> imageSha256;
  final Value<String?> receiptNetwork;
  final Value<String?> receiptTid;
  final Value<int?> receiptAmountPaisa;
  final Value<String?> receiptPayerName;
  final Value<String?> receiptPayerDigits;
  final Value<int?> receiptTime;
  final Value<bool> fieldsEdited;
  final Value<VerdictCode> verdict;
  final Value<String?> verdictReason;
  final Value<bool> holdDispatch;
  final Value<int?> matchedPaymentId;
  final Value<String?> candidatePaymentIds;
  final Value<CheckStatus> status;
  final Value<String?> orderNote;
  final Value<int> lastEvaluatedAt;
  const ScreenshotChecksCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.parentCheckId = const Value.absent(),
    this.counted = const Value.absent(),
    this.imageSha256 = const Value.absent(),
    this.receiptNetwork = const Value.absent(),
    this.receiptTid = const Value.absent(),
    this.receiptAmountPaisa = const Value.absent(),
    this.receiptPayerName = const Value.absent(),
    this.receiptPayerDigits = const Value.absent(),
    this.receiptTime = const Value.absent(),
    this.fieldsEdited = const Value.absent(),
    this.verdict = const Value.absent(),
    this.verdictReason = const Value.absent(),
    this.holdDispatch = const Value.absent(),
    this.matchedPaymentId = const Value.absent(),
    this.candidatePaymentIds = const Value.absent(),
    this.status = const Value.absent(),
    this.orderNote = const Value.absent(),
    this.lastEvaluatedAt = const Value.absent(),
  });
  ScreenshotChecksCompanion.insert({
    this.id = const Value.absent(),
    required int createdAt,
    this.parentCheckId = const Value.absent(),
    this.counted = const Value.absent(),
    required String imageSha256,
    this.receiptNetwork = const Value.absent(),
    this.receiptTid = const Value.absent(),
    this.receiptAmountPaisa = const Value.absent(),
    this.receiptPayerName = const Value.absent(),
    this.receiptPayerDigits = const Value.absent(),
    this.receiptTime = const Value.absent(),
    this.fieldsEdited = const Value.absent(),
    required VerdictCode verdict,
    this.verdictReason = const Value.absent(),
    this.holdDispatch = const Value.absent(),
    this.matchedPaymentId = const Value.absent(),
    this.candidatePaymentIds = const Value.absent(),
    this.status = const Value.absent(),
    this.orderNote = const Value.absent(),
    required int lastEvaluatedAt,
  }) : createdAt = Value(createdAt),
       imageSha256 = Value(imageSha256),
       verdict = Value(verdict),
       lastEvaluatedAt = Value(lastEvaluatedAt);
  static Insertable<ScreenshotCheckRow> custom({
    Expression<int>? id,
    Expression<int>? createdAt,
    Expression<int>? parentCheckId,
    Expression<bool>? counted,
    Expression<String>? imageSha256,
    Expression<String>? receiptNetwork,
    Expression<String>? receiptTid,
    Expression<int>? receiptAmountPaisa,
    Expression<String>? receiptPayerName,
    Expression<String>? receiptPayerDigits,
    Expression<int>? receiptTime,
    Expression<bool>? fieldsEdited,
    Expression<String>? verdict,
    Expression<String>? verdictReason,
    Expression<bool>? holdDispatch,
    Expression<int>? matchedPaymentId,
    Expression<String>? candidatePaymentIds,
    Expression<String>? status,
    Expression<String>? orderNote,
    Expression<int>? lastEvaluatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (parentCheckId != null) 'parent_check_id': parentCheckId,
      if (counted != null) 'counted': counted,
      if (imageSha256 != null) 'image_sha256': imageSha256,
      if (receiptNetwork != null) 'receipt_network': receiptNetwork,
      if (receiptTid != null) 'receipt_tid': receiptTid,
      if (receiptAmountPaisa != null)
        'receipt_amount_paisa': receiptAmountPaisa,
      if (receiptPayerName != null) 'receipt_payer_name': receiptPayerName,
      if (receiptPayerDigits != null)
        'receipt_payer_digits': receiptPayerDigits,
      if (receiptTime != null) 'receipt_time': receiptTime,
      if (fieldsEdited != null) 'fields_edited': fieldsEdited,
      if (verdict != null) 'verdict': verdict,
      if (verdictReason != null) 'verdict_reason': verdictReason,
      if (holdDispatch != null) 'hold_dispatch': holdDispatch,
      if (matchedPaymentId != null) 'matched_payment_id': matchedPaymentId,
      if (candidatePaymentIds != null)
        'candidate_payment_ids': candidatePaymentIds,
      if (status != null) 'status': status,
      if (orderNote != null) 'order_note': orderNote,
      if (lastEvaluatedAt != null) 'last_evaluated_at': lastEvaluatedAt,
    });
  }

  ScreenshotChecksCompanion copyWith({
    Value<int>? id,
    Value<int>? createdAt,
    Value<int?>? parentCheckId,
    Value<bool>? counted,
    Value<String>? imageSha256,
    Value<String?>? receiptNetwork,
    Value<String?>? receiptTid,
    Value<int?>? receiptAmountPaisa,
    Value<String?>? receiptPayerName,
    Value<String?>? receiptPayerDigits,
    Value<int?>? receiptTime,
    Value<bool>? fieldsEdited,
    Value<VerdictCode>? verdict,
    Value<String?>? verdictReason,
    Value<bool>? holdDispatch,
    Value<int?>? matchedPaymentId,
    Value<String?>? candidatePaymentIds,
    Value<CheckStatus>? status,
    Value<String?>? orderNote,
    Value<int>? lastEvaluatedAt,
  }) {
    return ScreenshotChecksCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      parentCheckId: parentCheckId ?? this.parentCheckId,
      counted: counted ?? this.counted,
      imageSha256: imageSha256 ?? this.imageSha256,
      receiptNetwork: receiptNetwork ?? this.receiptNetwork,
      receiptTid: receiptTid ?? this.receiptTid,
      receiptAmountPaisa: receiptAmountPaisa ?? this.receiptAmountPaisa,
      receiptPayerName: receiptPayerName ?? this.receiptPayerName,
      receiptPayerDigits: receiptPayerDigits ?? this.receiptPayerDigits,
      receiptTime: receiptTime ?? this.receiptTime,
      fieldsEdited: fieldsEdited ?? this.fieldsEdited,
      verdict: verdict ?? this.verdict,
      verdictReason: verdictReason ?? this.verdictReason,
      holdDispatch: holdDispatch ?? this.holdDispatch,
      matchedPaymentId: matchedPaymentId ?? this.matchedPaymentId,
      candidatePaymentIds: candidatePaymentIds ?? this.candidatePaymentIds,
      status: status ?? this.status,
      orderNote: orderNote ?? this.orderNote,
      lastEvaluatedAt: lastEvaluatedAt ?? this.lastEvaluatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (parentCheckId.present) {
      map['parent_check_id'] = Variable<int>(parentCheckId.value);
    }
    if (counted.present) {
      map['counted'] = Variable<bool>(counted.value);
    }
    if (imageSha256.present) {
      map['image_sha256'] = Variable<String>(imageSha256.value);
    }
    if (receiptNetwork.present) {
      map['receipt_network'] = Variable<String>(receiptNetwork.value);
    }
    if (receiptTid.present) {
      map['receipt_tid'] = Variable<String>(receiptTid.value);
    }
    if (receiptAmountPaisa.present) {
      map['receipt_amount_paisa'] = Variable<int>(receiptAmountPaisa.value);
    }
    if (receiptPayerName.present) {
      map['receipt_payer_name'] = Variable<String>(receiptPayerName.value);
    }
    if (receiptPayerDigits.present) {
      map['receipt_payer_digits'] = Variable<String>(receiptPayerDigits.value);
    }
    if (receiptTime.present) {
      map['receipt_time'] = Variable<int>(receiptTime.value);
    }
    if (fieldsEdited.present) {
      map['fields_edited'] = Variable<bool>(fieldsEdited.value);
    }
    if (verdict.present) {
      map['verdict'] = Variable<String>(
        $ScreenshotChecksTable.$converterverdict.toSql(verdict.value),
      );
    }
    if (verdictReason.present) {
      map['verdict_reason'] = Variable<String>(verdictReason.value);
    }
    if (holdDispatch.present) {
      map['hold_dispatch'] = Variable<bool>(holdDispatch.value);
    }
    if (matchedPaymentId.present) {
      map['matched_payment_id'] = Variable<int>(matchedPaymentId.value);
    }
    if (candidatePaymentIds.present) {
      map['candidate_payment_ids'] = Variable<String>(
        candidatePaymentIds.value,
      );
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $ScreenshotChecksTable.$converterstatus.toSql(status.value),
      );
    }
    if (orderNote.present) {
      map['order_note'] = Variable<String>(orderNote.value);
    }
    if (lastEvaluatedAt.present) {
      map['last_evaluated_at'] = Variable<int>(lastEvaluatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScreenshotChecksCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('parentCheckId: $parentCheckId, ')
          ..write('counted: $counted, ')
          ..write('imageSha256: $imageSha256, ')
          ..write('receiptNetwork: $receiptNetwork, ')
          ..write('receiptTid: $receiptTid, ')
          ..write('receiptAmountPaisa: $receiptAmountPaisa, ')
          ..write('receiptPayerName: $receiptPayerName, ')
          ..write('receiptPayerDigits: $receiptPayerDigits, ')
          ..write('receiptTime: $receiptTime, ')
          ..write('fieldsEdited: $fieldsEdited, ')
          ..write('verdict: $verdict, ')
          ..write('verdictReason: $verdictReason, ')
          ..write('holdDispatch: $holdDispatch, ')
          ..write('matchedPaymentId: $matchedPaymentId, ')
          ..write('candidatePaymentIds: $candidatePaymentIds, ')
          ..write('status: $status, ')
          ..write('orderNote: $orderNote, ')
          ..write('lastEvaluatedAt: $lastEvaluatedAt')
          ..write(')'))
        .toString();
  }
}

class $LedgerPaymentsTable extends LedgerPayments
    with TableInfo<$LedgerPaymentsTable, LedgerPaymentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LedgerPaymentsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sourcePackageMeta = const VerificationMeta(
    'sourcePackage',
  );
  @override
  late final GeneratedColumn<String> sourcePackage = GeneratedColumn<String>(
    'source_package',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PaymentNetwork, String> network =
      GeneratedColumn<String>(
        'network',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PaymentNetwork>($LedgerPaymentsTable.$converternetwork);
  static const VerificationMeta _amountPaisaMeta = const VerificationMeta(
    'amountPaisa',
  );
  @override
  late final GeneratedColumn<int> amountPaisa = GeneratedColumn<int>(
    'amount_paisa',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _senderNameMeta = const VerificationMeta(
    'senderName',
  );
  @override
  late final GeneratedColumn<String> senderName = GeneratedColumn<String>(
    'sender_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _senderDigitsMeta = const VerificationMeta(
    'senderDigits',
  );
  @override
  late final GeneratedColumn<String> senderDigits = GeneratedColumn<String>(
    'sender_digits',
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
  static const VerificationMeta _ingestedAtMeta = const VerificationMeta(
    'ingestedAt',
  );
  @override
  late final GeneratedColumn<int> ingestedAt = GeneratedColumn<int>(
    'ingested_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PaymentStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(PaymentStatus.unclaimed.name),
      ).withConverter<PaymentStatus>($LedgerPaymentsTable.$converterstatus);
  static const VerificationMeta _claimedByCheckIdMeta = const VerificationMeta(
    'claimedByCheckId',
  );
  @override
  late final GeneratedColumn<int> claimedByCheckId = GeneratedColumn<int>(
    'claimed_by_check_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES screenshot_checks (id)',
    ),
  );
  static const VerificationMeta _fulfilledAtMeta = const VerificationMeta(
    'fulfilledAt',
  );
  @override
  late final GeneratedColumn<int> fulfilledAt = GeneratedColumn<int>(
    'fulfilled_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dedupeKeyMeta = const VerificationMeta(
    'dedupeKey',
  );
  @override
  late final GeneratedColumn<String> dedupeKey = GeneratedColumn<String>(
    'dedupe_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourcePackage,
    network,
    amountPaisa,
    transactionId,
    senderName,
    senderDigits,
    receivedAt,
    ingestedAt,
    status,
    claimedByCheckId,
    fulfilledAt,
    dedupeKey,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ledger_payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<LedgerPaymentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source_package')) {
      context.handle(
        _sourcePackageMeta,
        sourcePackage.isAcceptableOrUnknown(
          data['source_package']!,
          _sourcePackageMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourcePackageMeta);
    }
    if (data.containsKey('amount_paisa')) {
      context.handle(
        _amountPaisaMeta,
        amountPaisa.isAcceptableOrUnknown(
          data['amount_paisa']!,
          _amountPaisaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaisaMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    }
    if (data.containsKey('sender_name')) {
      context.handle(
        _senderNameMeta,
        senderName.isAcceptableOrUnknown(data['sender_name']!, _senderNameMeta),
      );
    }
    if (data.containsKey('sender_digits')) {
      context.handle(
        _senderDigitsMeta,
        senderDigits.isAcceptableOrUnknown(
          data['sender_digits']!,
          _senderDigitsMeta,
        ),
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
    if (data.containsKey('ingested_at')) {
      context.handle(
        _ingestedAtMeta,
        ingestedAt.isAcceptableOrUnknown(data['ingested_at']!, _ingestedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_ingestedAtMeta);
    }
    if (data.containsKey('claimed_by_check_id')) {
      context.handle(
        _claimedByCheckIdMeta,
        claimedByCheckId.isAcceptableOrUnknown(
          data['claimed_by_check_id']!,
          _claimedByCheckIdMeta,
        ),
      );
    }
    if (data.containsKey('fulfilled_at')) {
      context.handle(
        _fulfilledAtMeta,
        fulfilledAt.isAcceptableOrUnknown(
          data['fulfilled_at']!,
          _fulfilledAtMeta,
        ),
      );
    }
    if (data.containsKey('dedupe_key')) {
      context.handle(
        _dedupeKeyMeta,
        dedupeKey.isAcceptableOrUnknown(data['dedupe_key']!, _dedupeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dedupeKeyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LedgerPaymentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LedgerPaymentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sourcePackage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_package'],
      )!,
      network: $LedgerPaymentsTable.$converternetwork.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}network'],
        )!,
      ),
      amountPaisa: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paisa'],
      )!,
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_id'],
      ),
      senderName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender_name'],
      ),
      senderDigits: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender_digits'],
      ),
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_at'],
      )!,
      ingestedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ingested_at'],
      )!,
      status: $LedgerPaymentsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      claimedByCheckId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}claimed_by_check_id'],
      ),
      fulfilledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fulfilled_at'],
      ),
      dedupeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dedupe_key'],
      )!,
    );
  }

  @override
  $LedgerPaymentsTable createAlias(String alias) {
    return $LedgerPaymentsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<PaymentNetwork, String, String> $converternetwork =
      const EnumNameConverter<PaymentNetwork>(PaymentNetwork.values);
  static JsonTypeConverter2<PaymentStatus, String, String> $converterstatus =
      const EnumNameConverter<PaymentStatus>(PaymentStatus.values);
}

class LedgerPaymentRow extends DataClass
    implements Insertable<LedgerPaymentRow> {
  final int id;
  final String sourcePackage;
  final PaymentNetwork network;
  final int amountPaisa;
  final String? transactionId;
  final String? senderName;
  final String? senderDigits;
  final int receivedAt;
  final int ingestedAt;
  final PaymentStatus status;
  final int? claimedByCheckId;
  final int? fulfilledAt;
  final String dedupeKey;
  const LedgerPaymentRow({
    required this.id,
    required this.sourcePackage,
    required this.network,
    required this.amountPaisa,
    this.transactionId,
    this.senderName,
    this.senderDigits,
    required this.receivedAt,
    required this.ingestedAt,
    required this.status,
    this.claimedByCheckId,
    this.fulfilledAt,
    required this.dedupeKey,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['source_package'] = Variable<String>(sourcePackage);
    {
      map['network'] = Variable<String>(
        $LedgerPaymentsTable.$converternetwork.toSql(network),
      );
    }
    map['amount_paisa'] = Variable<int>(amountPaisa);
    if (!nullToAbsent || transactionId != null) {
      map['transaction_id'] = Variable<String>(transactionId);
    }
    if (!nullToAbsent || senderName != null) {
      map['sender_name'] = Variable<String>(senderName);
    }
    if (!nullToAbsent || senderDigits != null) {
      map['sender_digits'] = Variable<String>(senderDigits);
    }
    map['received_at'] = Variable<int>(receivedAt);
    map['ingested_at'] = Variable<int>(ingestedAt);
    {
      map['status'] = Variable<String>(
        $LedgerPaymentsTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || claimedByCheckId != null) {
      map['claimed_by_check_id'] = Variable<int>(claimedByCheckId);
    }
    if (!nullToAbsent || fulfilledAt != null) {
      map['fulfilled_at'] = Variable<int>(fulfilledAt);
    }
    map['dedupe_key'] = Variable<String>(dedupeKey);
    return map;
  }

  LedgerPaymentsCompanion toCompanion(bool nullToAbsent) {
    return LedgerPaymentsCompanion(
      id: Value(id),
      sourcePackage: Value(sourcePackage),
      network: Value(network),
      amountPaisa: Value(amountPaisa),
      transactionId: transactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(transactionId),
      senderName: senderName == null && nullToAbsent
          ? const Value.absent()
          : Value(senderName),
      senderDigits: senderDigits == null && nullToAbsent
          ? const Value.absent()
          : Value(senderDigits),
      receivedAt: Value(receivedAt),
      ingestedAt: Value(ingestedAt),
      status: Value(status),
      claimedByCheckId: claimedByCheckId == null && nullToAbsent
          ? const Value.absent()
          : Value(claimedByCheckId),
      fulfilledAt: fulfilledAt == null && nullToAbsent
          ? const Value.absent()
          : Value(fulfilledAt),
      dedupeKey: Value(dedupeKey),
    );
  }

  factory LedgerPaymentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LedgerPaymentRow(
      id: serializer.fromJson<int>(json['id']),
      sourcePackage: serializer.fromJson<String>(json['sourcePackage']),
      network: $LedgerPaymentsTable.$converternetwork.fromJson(
        serializer.fromJson<String>(json['network']),
      ),
      amountPaisa: serializer.fromJson<int>(json['amountPaisa']),
      transactionId: serializer.fromJson<String?>(json['transactionId']),
      senderName: serializer.fromJson<String?>(json['senderName']),
      senderDigits: serializer.fromJson<String?>(json['senderDigits']),
      receivedAt: serializer.fromJson<int>(json['receivedAt']),
      ingestedAt: serializer.fromJson<int>(json['ingestedAt']),
      status: $LedgerPaymentsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      claimedByCheckId: serializer.fromJson<int?>(json['claimedByCheckId']),
      fulfilledAt: serializer.fromJson<int?>(json['fulfilledAt']),
      dedupeKey: serializer.fromJson<String>(json['dedupeKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sourcePackage': serializer.toJson<String>(sourcePackage),
      'network': serializer.toJson<String>(
        $LedgerPaymentsTable.$converternetwork.toJson(network),
      ),
      'amountPaisa': serializer.toJson<int>(amountPaisa),
      'transactionId': serializer.toJson<String?>(transactionId),
      'senderName': serializer.toJson<String?>(senderName),
      'senderDigits': serializer.toJson<String?>(senderDigits),
      'receivedAt': serializer.toJson<int>(receivedAt),
      'ingestedAt': serializer.toJson<int>(ingestedAt),
      'status': serializer.toJson<String>(
        $LedgerPaymentsTable.$converterstatus.toJson(status),
      ),
      'claimedByCheckId': serializer.toJson<int?>(claimedByCheckId),
      'fulfilledAt': serializer.toJson<int?>(fulfilledAt),
      'dedupeKey': serializer.toJson<String>(dedupeKey),
    };
  }

  LedgerPaymentRow copyWith({
    int? id,
    String? sourcePackage,
    PaymentNetwork? network,
    int? amountPaisa,
    Value<String?> transactionId = const Value.absent(),
    Value<String?> senderName = const Value.absent(),
    Value<String?> senderDigits = const Value.absent(),
    int? receivedAt,
    int? ingestedAt,
    PaymentStatus? status,
    Value<int?> claimedByCheckId = const Value.absent(),
    Value<int?> fulfilledAt = const Value.absent(),
    String? dedupeKey,
  }) => LedgerPaymentRow(
    id: id ?? this.id,
    sourcePackage: sourcePackage ?? this.sourcePackage,
    network: network ?? this.network,
    amountPaisa: amountPaisa ?? this.amountPaisa,
    transactionId: transactionId.present
        ? transactionId.value
        : this.transactionId,
    senderName: senderName.present ? senderName.value : this.senderName,
    senderDigits: senderDigits.present ? senderDigits.value : this.senderDigits,
    receivedAt: receivedAt ?? this.receivedAt,
    ingestedAt: ingestedAt ?? this.ingestedAt,
    status: status ?? this.status,
    claimedByCheckId: claimedByCheckId.present
        ? claimedByCheckId.value
        : this.claimedByCheckId,
    fulfilledAt: fulfilledAt.present ? fulfilledAt.value : this.fulfilledAt,
    dedupeKey: dedupeKey ?? this.dedupeKey,
  );
  LedgerPaymentRow copyWithCompanion(LedgerPaymentsCompanion data) {
    return LedgerPaymentRow(
      id: data.id.present ? data.id.value : this.id,
      sourcePackage: data.sourcePackage.present
          ? data.sourcePackage.value
          : this.sourcePackage,
      network: data.network.present ? data.network.value : this.network,
      amountPaisa: data.amountPaisa.present
          ? data.amountPaisa.value
          : this.amountPaisa,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      senderName: data.senderName.present
          ? data.senderName.value
          : this.senderName,
      senderDigits: data.senderDigits.present
          ? data.senderDigits.value
          : this.senderDigits,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
      ingestedAt: data.ingestedAt.present
          ? data.ingestedAt.value
          : this.ingestedAt,
      status: data.status.present ? data.status.value : this.status,
      claimedByCheckId: data.claimedByCheckId.present
          ? data.claimedByCheckId.value
          : this.claimedByCheckId,
      fulfilledAt: data.fulfilledAt.present
          ? data.fulfilledAt.value
          : this.fulfilledAt,
      dedupeKey: data.dedupeKey.present ? data.dedupeKey.value : this.dedupeKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LedgerPaymentRow(')
          ..write('id: $id, ')
          ..write('sourcePackage: $sourcePackage, ')
          ..write('network: $network, ')
          ..write('amountPaisa: $amountPaisa, ')
          ..write('transactionId: $transactionId, ')
          ..write('senderName: $senderName, ')
          ..write('senderDigits: $senderDigits, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('ingestedAt: $ingestedAt, ')
          ..write('status: $status, ')
          ..write('claimedByCheckId: $claimedByCheckId, ')
          ..write('fulfilledAt: $fulfilledAt, ')
          ..write('dedupeKey: $dedupeKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sourcePackage,
    network,
    amountPaisa,
    transactionId,
    senderName,
    senderDigits,
    receivedAt,
    ingestedAt,
    status,
    claimedByCheckId,
    fulfilledAt,
    dedupeKey,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LedgerPaymentRow &&
          other.id == this.id &&
          other.sourcePackage == this.sourcePackage &&
          other.network == this.network &&
          other.amountPaisa == this.amountPaisa &&
          other.transactionId == this.transactionId &&
          other.senderName == this.senderName &&
          other.senderDigits == this.senderDigits &&
          other.receivedAt == this.receivedAt &&
          other.ingestedAt == this.ingestedAt &&
          other.status == this.status &&
          other.claimedByCheckId == this.claimedByCheckId &&
          other.fulfilledAt == this.fulfilledAt &&
          other.dedupeKey == this.dedupeKey);
}

class LedgerPaymentsCompanion extends UpdateCompanion<LedgerPaymentRow> {
  final Value<int> id;
  final Value<String> sourcePackage;
  final Value<PaymentNetwork> network;
  final Value<int> amountPaisa;
  final Value<String?> transactionId;
  final Value<String?> senderName;
  final Value<String?> senderDigits;
  final Value<int> receivedAt;
  final Value<int> ingestedAt;
  final Value<PaymentStatus> status;
  final Value<int?> claimedByCheckId;
  final Value<int?> fulfilledAt;
  final Value<String> dedupeKey;
  const LedgerPaymentsCompanion({
    this.id = const Value.absent(),
    this.sourcePackage = const Value.absent(),
    this.network = const Value.absent(),
    this.amountPaisa = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.senderName = const Value.absent(),
    this.senderDigits = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.ingestedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.claimedByCheckId = const Value.absent(),
    this.fulfilledAt = const Value.absent(),
    this.dedupeKey = const Value.absent(),
  });
  LedgerPaymentsCompanion.insert({
    this.id = const Value.absent(),
    required String sourcePackage,
    required PaymentNetwork network,
    required int amountPaisa,
    this.transactionId = const Value.absent(),
    this.senderName = const Value.absent(),
    this.senderDigits = const Value.absent(),
    required int receivedAt,
    required int ingestedAt,
    this.status = const Value.absent(),
    this.claimedByCheckId = const Value.absent(),
    this.fulfilledAt = const Value.absent(),
    required String dedupeKey,
  }) : sourcePackage = Value(sourcePackage),
       network = Value(network),
       amountPaisa = Value(amountPaisa),
       receivedAt = Value(receivedAt),
       ingestedAt = Value(ingestedAt),
       dedupeKey = Value(dedupeKey);
  static Insertable<LedgerPaymentRow> custom({
    Expression<int>? id,
    Expression<String>? sourcePackage,
    Expression<String>? network,
    Expression<int>? amountPaisa,
    Expression<String>? transactionId,
    Expression<String>? senderName,
    Expression<String>? senderDigits,
    Expression<int>? receivedAt,
    Expression<int>? ingestedAt,
    Expression<String>? status,
    Expression<int>? claimedByCheckId,
    Expression<int>? fulfilledAt,
    Expression<String>? dedupeKey,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourcePackage != null) 'source_package': sourcePackage,
      if (network != null) 'network': network,
      if (amountPaisa != null) 'amount_paisa': amountPaisa,
      if (transactionId != null) 'transaction_id': transactionId,
      if (senderName != null) 'sender_name': senderName,
      if (senderDigits != null) 'sender_digits': senderDigits,
      if (receivedAt != null) 'received_at': receivedAt,
      if (ingestedAt != null) 'ingested_at': ingestedAt,
      if (status != null) 'status': status,
      if (claimedByCheckId != null) 'claimed_by_check_id': claimedByCheckId,
      if (fulfilledAt != null) 'fulfilled_at': fulfilledAt,
      if (dedupeKey != null) 'dedupe_key': dedupeKey,
    });
  }

  LedgerPaymentsCompanion copyWith({
    Value<int>? id,
    Value<String>? sourcePackage,
    Value<PaymentNetwork>? network,
    Value<int>? amountPaisa,
    Value<String?>? transactionId,
    Value<String?>? senderName,
    Value<String?>? senderDigits,
    Value<int>? receivedAt,
    Value<int>? ingestedAt,
    Value<PaymentStatus>? status,
    Value<int?>? claimedByCheckId,
    Value<int?>? fulfilledAt,
    Value<String>? dedupeKey,
  }) {
    return LedgerPaymentsCompanion(
      id: id ?? this.id,
      sourcePackage: sourcePackage ?? this.sourcePackage,
      network: network ?? this.network,
      amountPaisa: amountPaisa ?? this.amountPaisa,
      transactionId: transactionId ?? this.transactionId,
      senderName: senderName ?? this.senderName,
      senderDigits: senderDigits ?? this.senderDigits,
      receivedAt: receivedAt ?? this.receivedAt,
      ingestedAt: ingestedAt ?? this.ingestedAt,
      status: status ?? this.status,
      claimedByCheckId: claimedByCheckId ?? this.claimedByCheckId,
      fulfilledAt: fulfilledAt ?? this.fulfilledAt,
      dedupeKey: dedupeKey ?? this.dedupeKey,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sourcePackage.present) {
      map['source_package'] = Variable<String>(sourcePackage.value);
    }
    if (network.present) {
      map['network'] = Variable<String>(
        $LedgerPaymentsTable.$converternetwork.toSql(network.value),
      );
    }
    if (amountPaisa.present) {
      map['amount_paisa'] = Variable<int>(amountPaisa.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (senderName.present) {
      map['sender_name'] = Variable<String>(senderName.value);
    }
    if (senderDigits.present) {
      map['sender_digits'] = Variable<String>(senderDigits.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<int>(receivedAt.value);
    }
    if (ingestedAt.present) {
      map['ingested_at'] = Variable<int>(ingestedAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $LedgerPaymentsTable.$converterstatus.toSql(status.value),
      );
    }
    if (claimedByCheckId.present) {
      map['claimed_by_check_id'] = Variable<int>(claimedByCheckId.value);
    }
    if (fulfilledAt.present) {
      map['fulfilled_at'] = Variable<int>(fulfilledAt.value);
    }
    if (dedupeKey.present) {
      map['dedupe_key'] = Variable<String>(dedupeKey.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LedgerPaymentsCompanion(')
          ..write('id: $id, ')
          ..write('sourcePackage: $sourcePackage, ')
          ..write('network: $network, ')
          ..write('amountPaisa: $amountPaisa, ')
          ..write('transactionId: $transactionId, ')
          ..write('senderName: $senderName, ')
          ..write('senderDigits: $senderDigits, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('ingestedAt: $ingestedAt, ')
          ..write('status: $status, ')
          ..write('claimedByCheckId: $claimedByCheckId, ')
          ..write('fulfilledAt: $fulfilledAt, ')
          ..write('dedupeKey: $dedupeKey')
          ..write(')'))
        .toString();
  }
}

class $UsedReceiptsTable extends UsedReceipts
    with TableInfo<$UsedReceiptsTable, UsedReceiptRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UsedReceiptsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _receiptTidMeta = const VerificationMeta(
    'receiptTid',
  );
  @override
  late final GeneratedColumn<String> receiptTid = GeneratedColumn<String>(
    'receipt_tid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _checkIdMeta = const VerificationMeta(
    'checkId',
  );
  @override
  late final GeneratedColumn<int> checkId = GeneratedColumn<int>(
    'check_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES screenshot_checks (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<UsedReceiptSource, String>
  source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<UsedReceiptSource>($UsedReceiptsTable.$convertersource);
  static const VerificationMeta _usedAtMeta = const VerificationMeta('usedAt');
  @override
  late final GeneratedColumn<int> usedAt = GeneratedColumn<int>(
    'used_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [receiptTid, checkId, source, usedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'used_receipts';
  @override
  VerificationContext validateIntegrity(
    Insertable<UsedReceiptRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('receipt_tid')) {
      context.handle(
        _receiptTidMeta,
        receiptTid.isAcceptableOrUnknown(data['receipt_tid']!, _receiptTidMeta),
      );
    } else if (isInserting) {
      context.missing(_receiptTidMeta);
    }
    if (data.containsKey('check_id')) {
      context.handle(
        _checkIdMeta,
        checkId.isAcceptableOrUnknown(data['check_id']!, _checkIdMeta),
      );
    } else if (isInserting) {
      context.missing(_checkIdMeta);
    }
    if (data.containsKey('used_at')) {
      context.handle(
        _usedAtMeta,
        usedAt.isAcceptableOrUnknown(data['used_at']!, _usedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_usedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {receiptTid};
  @override
  UsedReceiptRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UsedReceiptRow(
      receiptTid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}receipt_tid'],
      )!,
      checkId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}check_id'],
      )!,
      source: $UsedReceiptsTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      usedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}used_at'],
      )!,
    );
  }

  @override
  $UsedReceiptsTable createAlias(String alias) {
    return $UsedReceiptsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<UsedReceiptSource, String, String>
  $convertersource = const EnumNameConverter<UsedReceiptSource>(
    UsedReceiptSource.values,
  );
}

class UsedReceiptRow extends DataClass implements Insertable<UsedReceiptRow> {
  final String receiptTid;
  final int checkId;
  final UsedReceiptSource source;
  final int usedAt;
  const UsedReceiptRow({
    required this.receiptTid,
    required this.checkId,
    required this.source,
    required this.usedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['receipt_tid'] = Variable<String>(receiptTid);
    map['check_id'] = Variable<int>(checkId);
    {
      map['source'] = Variable<String>(
        $UsedReceiptsTable.$convertersource.toSql(source),
      );
    }
    map['used_at'] = Variable<int>(usedAt);
    return map;
  }

  UsedReceiptsCompanion toCompanion(bool nullToAbsent) {
    return UsedReceiptsCompanion(
      receiptTid: Value(receiptTid),
      checkId: Value(checkId),
      source: Value(source),
      usedAt: Value(usedAt),
    );
  }

  factory UsedReceiptRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UsedReceiptRow(
      receiptTid: serializer.fromJson<String>(json['receiptTid']),
      checkId: serializer.fromJson<int>(json['checkId']),
      source: $UsedReceiptsTable.$convertersource.fromJson(
        serializer.fromJson<String>(json['source']),
      ),
      usedAt: serializer.fromJson<int>(json['usedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'receiptTid': serializer.toJson<String>(receiptTid),
      'checkId': serializer.toJson<int>(checkId),
      'source': serializer.toJson<String>(
        $UsedReceiptsTable.$convertersource.toJson(source),
      ),
      'usedAt': serializer.toJson<int>(usedAt),
    };
  }

  UsedReceiptRow copyWith({
    String? receiptTid,
    int? checkId,
    UsedReceiptSource? source,
    int? usedAt,
  }) => UsedReceiptRow(
    receiptTid: receiptTid ?? this.receiptTid,
    checkId: checkId ?? this.checkId,
    source: source ?? this.source,
    usedAt: usedAt ?? this.usedAt,
  );
  UsedReceiptRow copyWithCompanion(UsedReceiptsCompanion data) {
    return UsedReceiptRow(
      receiptTid: data.receiptTid.present
          ? data.receiptTid.value
          : this.receiptTid,
      checkId: data.checkId.present ? data.checkId.value : this.checkId,
      source: data.source.present ? data.source.value : this.source,
      usedAt: data.usedAt.present ? data.usedAt.value : this.usedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UsedReceiptRow(')
          ..write('receiptTid: $receiptTid, ')
          ..write('checkId: $checkId, ')
          ..write('source: $source, ')
          ..write('usedAt: $usedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(receiptTid, checkId, source, usedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UsedReceiptRow &&
          other.receiptTid == this.receiptTid &&
          other.checkId == this.checkId &&
          other.source == this.source &&
          other.usedAt == this.usedAt);
}

class UsedReceiptsCompanion extends UpdateCompanion<UsedReceiptRow> {
  final Value<String> receiptTid;
  final Value<int> checkId;
  final Value<UsedReceiptSource> source;
  final Value<int> usedAt;
  final Value<int> rowid;
  const UsedReceiptsCompanion({
    this.receiptTid = const Value.absent(),
    this.checkId = const Value.absent(),
    this.source = const Value.absent(),
    this.usedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UsedReceiptsCompanion.insert({
    required String receiptTid,
    required int checkId,
    required UsedReceiptSource source,
    required int usedAt,
    this.rowid = const Value.absent(),
  }) : receiptTid = Value(receiptTid),
       checkId = Value(checkId),
       source = Value(source),
       usedAt = Value(usedAt);
  static Insertable<UsedReceiptRow> custom({
    Expression<String>? receiptTid,
    Expression<int>? checkId,
    Expression<String>? source,
    Expression<int>? usedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (receiptTid != null) 'receipt_tid': receiptTid,
      if (checkId != null) 'check_id': checkId,
      if (source != null) 'source': source,
      if (usedAt != null) 'used_at': usedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UsedReceiptsCompanion copyWith({
    Value<String>? receiptTid,
    Value<int>? checkId,
    Value<UsedReceiptSource>? source,
    Value<int>? usedAt,
    Value<int>? rowid,
  }) {
    return UsedReceiptsCompanion(
      receiptTid: receiptTid ?? this.receiptTid,
      checkId: checkId ?? this.checkId,
      source: source ?? this.source,
      usedAt: usedAt ?? this.usedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (receiptTid.present) {
      map['receipt_tid'] = Variable<String>(receiptTid.value);
    }
    if (checkId.present) {
      map['check_id'] = Variable<int>(checkId.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $UsedReceiptsTable.$convertersource.toSql(source.value),
      );
    }
    if (usedAt.present) {
      map['used_at'] = Variable<int>(usedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsedReceiptsCompanion(')
          ..write('receiptTid: $receiptTid, ')
          ..write('checkId: $checkId, ')
          ..write('source: $source, ')
          ..write('usedAt: $usedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConflictsTable extends Conflicts
    with TableInfo<$ConflictsTable, ConflictRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConflictsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _paymentIdMeta = const VerificationMeta(
    'paymentId',
  );
  @override
  late final GeneratedColumn<int> paymentId = GeneratedColumn<int>(
    'payment_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES ledger_payments (id)',
    ),
  );
  static const VerificationMeta _checkAIdMeta = const VerificationMeta(
    'checkAId',
  );
  @override
  late final GeneratedColumn<int> checkAId = GeneratedColumn<int>(
    'check_a_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES screenshot_checks (id)',
    ),
  );
  static const VerificationMeta _checkBIdMeta = const VerificationMeta(
    'checkBId',
  );
  @override
  late final GeneratedColumn<int> checkBId = GeneratedColumn<int>(
    'check_b_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES screenshot_checks (id)',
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
  static const VerificationMeta _resolvedAtMeta = const VerificationMeta(
    'resolvedAt',
  );
  @override
  late final GeneratedColumn<int> resolvedAt = GeneratedColumn<int>(
    'resolved_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ConflictResolution?, String>
  resolution = GeneratedColumn<String>(
    'resolution',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<ConflictResolution?>($ConflictsTable.$converterresolutionn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    paymentId,
    checkAId,
    checkBId,
    createdAt,
    resolvedAt,
    resolution,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conflicts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConflictRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('payment_id')) {
      context.handle(
        _paymentIdMeta,
        paymentId.isAcceptableOrUnknown(data['payment_id']!, _paymentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_paymentIdMeta);
    }
    if (data.containsKey('check_a_id')) {
      context.handle(
        _checkAIdMeta,
        checkAId.isAcceptableOrUnknown(data['check_a_id']!, _checkAIdMeta),
      );
    } else if (isInserting) {
      context.missing(_checkAIdMeta);
    }
    if (data.containsKey('check_b_id')) {
      context.handle(
        _checkBIdMeta,
        checkBId.isAcceptableOrUnknown(data['check_b_id']!, _checkBIdMeta),
      );
    } else if (isInserting) {
      context.missing(_checkBIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('resolved_at')) {
      context.handle(
        _resolvedAtMeta,
        resolvedAt.isAcceptableOrUnknown(data['resolved_at']!, _resolvedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ConflictRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConflictRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      paymentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}payment_id'],
      )!,
      checkAId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}check_a_id'],
      )!,
      checkBId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}check_b_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      resolvedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}resolved_at'],
      ),
      resolution: $ConflictsTable.$converterresolutionn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}resolution'],
        ),
      ),
    );
  }

  @override
  $ConflictsTable createAlias(String alias) {
    return $ConflictsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ConflictResolution, String, String>
  $converterresolution = const EnumNameConverter<ConflictResolution>(
    ConflictResolution.values,
  );
  static JsonTypeConverter2<ConflictResolution?, String?, String?>
  $converterresolutionn = JsonTypeConverter2.asNullable($converterresolution);
}

class ConflictRow extends DataClass implements Insertable<ConflictRow> {
  final int id;
  final int paymentId;
  final int checkAId;
  final int checkBId;
  final int createdAt;
  final int? resolvedAt;
  final ConflictResolution? resolution;
  const ConflictRow({
    required this.id,
    required this.paymentId,
    required this.checkAId,
    required this.checkBId,
    required this.createdAt,
    this.resolvedAt,
    this.resolution,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['payment_id'] = Variable<int>(paymentId);
    map['check_a_id'] = Variable<int>(checkAId);
    map['check_b_id'] = Variable<int>(checkBId);
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || resolvedAt != null) {
      map['resolved_at'] = Variable<int>(resolvedAt);
    }
    if (!nullToAbsent || resolution != null) {
      map['resolution'] = Variable<String>(
        $ConflictsTable.$converterresolutionn.toSql(resolution),
      );
    }
    return map;
  }

  ConflictsCompanion toCompanion(bool nullToAbsent) {
    return ConflictsCompanion(
      id: Value(id),
      paymentId: Value(paymentId),
      checkAId: Value(checkAId),
      checkBId: Value(checkBId),
      createdAt: Value(createdAt),
      resolvedAt: resolvedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedAt),
      resolution: resolution == null && nullToAbsent
          ? const Value.absent()
          : Value(resolution),
    );
  }

  factory ConflictRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConflictRow(
      id: serializer.fromJson<int>(json['id']),
      paymentId: serializer.fromJson<int>(json['paymentId']),
      checkAId: serializer.fromJson<int>(json['checkAId']),
      checkBId: serializer.fromJson<int>(json['checkBId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      resolvedAt: serializer.fromJson<int?>(json['resolvedAt']),
      resolution: $ConflictsTable.$converterresolutionn.fromJson(
        serializer.fromJson<String?>(json['resolution']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'paymentId': serializer.toJson<int>(paymentId),
      'checkAId': serializer.toJson<int>(checkAId),
      'checkBId': serializer.toJson<int>(checkBId),
      'createdAt': serializer.toJson<int>(createdAt),
      'resolvedAt': serializer.toJson<int?>(resolvedAt),
      'resolution': serializer.toJson<String?>(
        $ConflictsTable.$converterresolutionn.toJson(resolution),
      ),
    };
  }

  ConflictRow copyWith({
    int? id,
    int? paymentId,
    int? checkAId,
    int? checkBId,
    int? createdAt,
    Value<int?> resolvedAt = const Value.absent(),
    Value<ConflictResolution?> resolution = const Value.absent(),
  }) => ConflictRow(
    id: id ?? this.id,
    paymentId: paymentId ?? this.paymentId,
    checkAId: checkAId ?? this.checkAId,
    checkBId: checkBId ?? this.checkBId,
    createdAt: createdAt ?? this.createdAt,
    resolvedAt: resolvedAt.present ? resolvedAt.value : this.resolvedAt,
    resolution: resolution.present ? resolution.value : this.resolution,
  );
  ConflictRow copyWithCompanion(ConflictsCompanion data) {
    return ConflictRow(
      id: data.id.present ? data.id.value : this.id,
      paymentId: data.paymentId.present ? data.paymentId.value : this.paymentId,
      checkAId: data.checkAId.present ? data.checkAId.value : this.checkAId,
      checkBId: data.checkBId.present ? data.checkBId.value : this.checkBId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      resolvedAt: data.resolvedAt.present
          ? data.resolvedAt.value
          : this.resolvedAt,
      resolution: data.resolution.present
          ? data.resolution.value
          : this.resolution,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConflictRow(')
          ..write('id: $id, ')
          ..write('paymentId: $paymentId, ')
          ..write('checkAId: $checkAId, ')
          ..write('checkBId: $checkBId, ')
          ..write('createdAt: $createdAt, ')
          ..write('resolvedAt: $resolvedAt, ')
          ..write('resolution: $resolution')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    paymentId,
    checkAId,
    checkBId,
    createdAt,
    resolvedAt,
    resolution,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConflictRow &&
          other.id == this.id &&
          other.paymentId == this.paymentId &&
          other.checkAId == this.checkAId &&
          other.checkBId == this.checkBId &&
          other.createdAt == this.createdAt &&
          other.resolvedAt == this.resolvedAt &&
          other.resolution == this.resolution);
}

class ConflictsCompanion extends UpdateCompanion<ConflictRow> {
  final Value<int> id;
  final Value<int> paymentId;
  final Value<int> checkAId;
  final Value<int> checkBId;
  final Value<int> createdAt;
  final Value<int?> resolvedAt;
  final Value<ConflictResolution?> resolution;
  const ConflictsCompanion({
    this.id = const Value.absent(),
    this.paymentId = const Value.absent(),
    this.checkAId = const Value.absent(),
    this.checkBId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    this.resolution = const Value.absent(),
  });
  ConflictsCompanion.insert({
    this.id = const Value.absent(),
    required int paymentId,
    required int checkAId,
    required int checkBId,
    required int createdAt,
    this.resolvedAt = const Value.absent(),
    this.resolution = const Value.absent(),
  }) : paymentId = Value(paymentId),
       checkAId = Value(checkAId),
       checkBId = Value(checkBId),
       createdAt = Value(createdAt);
  static Insertable<ConflictRow> custom({
    Expression<int>? id,
    Expression<int>? paymentId,
    Expression<int>? checkAId,
    Expression<int>? checkBId,
    Expression<int>? createdAt,
    Expression<int>? resolvedAt,
    Expression<String>? resolution,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (paymentId != null) 'payment_id': paymentId,
      if (checkAId != null) 'check_a_id': checkAId,
      if (checkBId != null) 'check_b_id': checkBId,
      if (createdAt != null) 'created_at': createdAt,
      if (resolvedAt != null) 'resolved_at': resolvedAt,
      if (resolution != null) 'resolution': resolution,
    });
  }

  ConflictsCompanion copyWith({
    Value<int>? id,
    Value<int>? paymentId,
    Value<int>? checkAId,
    Value<int>? checkBId,
    Value<int>? createdAt,
    Value<int?>? resolvedAt,
    Value<ConflictResolution?>? resolution,
  }) {
    return ConflictsCompanion(
      id: id ?? this.id,
      paymentId: paymentId ?? this.paymentId,
      checkAId: checkAId ?? this.checkAId,
      checkBId: checkBId ?? this.checkBId,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      resolution: resolution ?? this.resolution,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (paymentId.present) {
      map['payment_id'] = Variable<int>(paymentId.value);
    }
    if (checkAId.present) {
      map['check_a_id'] = Variable<int>(checkAId.value);
    }
    if (checkBId.present) {
      map['check_b_id'] = Variable<int>(checkBId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (resolvedAt.present) {
      map['resolved_at'] = Variable<int>(resolvedAt.value);
    }
    if (resolution.present) {
      map['resolution'] = Variable<String>(
        $ConflictsTable.$converterresolutionn.toSql(resolution.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConflictsCompanion(')
          ..write('id: $id, ')
          ..write('paymentId: $paymentId, ')
          ..write('checkAId: $checkAId, ')
          ..write('checkBId: $checkBId, ')
          ..write('createdAt: $createdAt, ')
          ..write('resolvedAt: $resolvedAt, ')
          ..write('resolution: $resolution')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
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
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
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
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FreeUsageTable extends FreeUsage
    with TableInfo<$FreeUsageTable, FreeUsageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FreeUsageTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _weekStartMeta = const VerificationMeta(
    'weekStart',
  );
  @override
  late final GeneratedColumn<int> weekStart = GeneratedColumn<int>(
    'week_start',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _usedMeta = const VerificationMeta('used');
  @override
  late final GeneratedColumn<int> used = GeneratedColumn<int>(
    'used',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [weekStart, used];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'free_usage';
  @override
  VerificationContext validateIntegrity(
    Insertable<FreeUsageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('week_start')) {
      context.handle(
        _weekStartMeta,
        weekStart.isAcceptableOrUnknown(data['week_start']!, _weekStartMeta),
      );
    }
    if (data.containsKey('used')) {
      context.handle(
        _usedMeta,
        used.isAcceptableOrUnknown(data['used']!, _usedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {weekStart};
  @override
  FreeUsageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FreeUsageRow(
      weekStart: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}week_start'],
      )!,
      used: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}used'],
      )!,
    );
  }

  @override
  $FreeUsageTable createAlias(String alias) {
    return $FreeUsageTable(attachedDatabase, alias);
  }
}

class FreeUsageRow extends DataClass implements Insertable<FreeUsageRow> {
  /// Monday 00:00 Pakistan time, as UTC epoch milliseconds.
  final int weekStart;
  final int used;
  const FreeUsageRow({required this.weekStart, required this.used});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['week_start'] = Variable<int>(weekStart);
    map['used'] = Variable<int>(used);
    return map;
  }

  FreeUsageCompanion toCompanion(bool nullToAbsent) {
    return FreeUsageCompanion(weekStart: Value(weekStart), used: Value(used));
  }

  factory FreeUsageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FreeUsageRow(
      weekStart: serializer.fromJson<int>(json['weekStart']),
      used: serializer.fromJson<int>(json['used']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'weekStart': serializer.toJson<int>(weekStart),
      'used': serializer.toJson<int>(used),
    };
  }

  FreeUsageRow copyWith({int? weekStart, int? used}) => FreeUsageRow(
    weekStart: weekStart ?? this.weekStart,
    used: used ?? this.used,
  );
  FreeUsageRow copyWithCompanion(FreeUsageCompanion data) {
    return FreeUsageRow(
      weekStart: data.weekStart.present ? data.weekStart.value : this.weekStart,
      used: data.used.present ? data.used.value : this.used,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FreeUsageRow(')
          ..write('weekStart: $weekStart, ')
          ..write('used: $used')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(weekStart, used);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FreeUsageRow &&
          other.weekStart == this.weekStart &&
          other.used == this.used);
}

class FreeUsageCompanion extends UpdateCompanion<FreeUsageRow> {
  final Value<int> weekStart;
  final Value<int> used;
  const FreeUsageCompanion({
    this.weekStart = const Value.absent(),
    this.used = const Value.absent(),
  });
  FreeUsageCompanion.insert({
    this.weekStart = const Value.absent(),
    this.used = const Value.absent(),
  });
  static Insertable<FreeUsageRow> custom({
    Expression<int>? weekStart,
    Expression<int>? used,
  }) {
    return RawValuesInsertable({
      if (weekStart != null) 'week_start': weekStart,
      if (used != null) 'used': used,
    });
  }

  FreeUsageCompanion copyWith({Value<int>? weekStart, Value<int>? used}) {
    return FreeUsageCompanion(
      weekStart: weekStart ?? this.weekStart,
      used: used ?? this.used,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (weekStart.present) {
      map['week_start'] = Variable<int>(weekStart.value);
    }
    if (used.present) {
      map['used'] = Variable<int>(used.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FreeUsageCompanion(')
          ..write('weekStart: $weekStart, ')
          ..write('used: $used')
          ..write(')'))
        .toString();
  }
}

class $TrackingGapsTable extends TrackingGaps
    with TableInfo<$TrackingGapsTable, TrackingGapRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrackingGapsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _startAtMeta = const VerificationMeta(
    'startAt',
  );
  @override
  late final GeneratedColumn<int> startAt = GeneratedColumn<int>(
    'start_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endAtMeta = const VerificationMeta('endAt');
  @override
  late final GeneratedColumn<int> endAt = GeneratedColumn<int>(
    'end_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, startAt, endAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tracking_gaps';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrackingGapRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('start_at')) {
      context.handle(
        _startAtMeta,
        startAt.isAcceptableOrUnknown(data['start_at']!, _startAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startAtMeta);
    }
    if (data.containsKey('end_at')) {
      context.handle(
        _endAtMeta,
        endAt.isAcceptableOrUnknown(data['end_at']!, _endAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TrackingGapRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackingGapRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      startAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_at'],
      )!,
      endAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_at'],
      ),
    );
  }

  @override
  $TrackingGapsTable createAlias(String alias) {
    return $TrackingGapsTable(attachedDatabase, alias);
  }
}

class TrackingGapRow extends DataClass implements Insertable<TrackingGapRow> {
  final int id;
  final int startAt;

  /// Null while the gap is still open.
  final int? endAt;
  const TrackingGapRow({required this.id, required this.startAt, this.endAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['start_at'] = Variable<int>(startAt);
    if (!nullToAbsent || endAt != null) {
      map['end_at'] = Variable<int>(endAt);
    }
    return map;
  }

  TrackingGapsCompanion toCompanion(bool nullToAbsent) {
    return TrackingGapsCompanion(
      id: Value(id),
      startAt: Value(startAt),
      endAt: endAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endAt),
    );
  }

  factory TrackingGapRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackingGapRow(
      id: serializer.fromJson<int>(json['id']),
      startAt: serializer.fromJson<int>(json['startAt']),
      endAt: serializer.fromJson<int?>(json['endAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'startAt': serializer.toJson<int>(startAt),
      'endAt': serializer.toJson<int?>(endAt),
    };
  }

  TrackingGapRow copyWith({
    int? id,
    int? startAt,
    Value<int?> endAt = const Value.absent(),
  }) => TrackingGapRow(
    id: id ?? this.id,
    startAt: startAt ?? this.startAt,
    endAt: endAt.present ? endAt.value : this.endAt,
  );
  TrackingGapRow copyWithCompanion(TrackingGapsCompanion data) {
    return TrackingGapRow(
      id: data.id.present ? data.id.value : this.id,
      startAt: data.startAt.present ? data.startAt.value : this.startAt,
      endAt: data.endAt.present ? data.endAt.value : this.endAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackingGapRow(')
          ..write('id: $id, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, startAt, endAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrackingGapRow &&
          other.id == this.id &&
          other.startAt == this.startAt &&
          other.endAt == this.endAt);
}

class TrackingGapsCompanion extends UpdateCompanion<TrackingGapRow> {
  final Value<int> id;
  final Value<int> startAt;
  final Value<int?> endAt;
  const TrackingGapsCompanion({
    this.id = const Value.absent(),
    this.startAt = const Value.absent(),
    this.endAt = const Value.absent(),
  });
  TrackingGapsCompanion.insert({
    this.id = const Value.absent(),
    required int startAt,
    this.endAt = const Value.absent(),
  }) : startAt = Value(startAt);
  static Insertable<TrackingGapRow> custom({
    Expression<int>? id,
    Expression<int>? startAt,
    Expression<int>? endAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startAt != null) 'start_at': startAt,
      if (endAt != null) 'end_at': endAt,
    });
  }

  TrackingGapsCompanion copyWith({
    Value<int>? id,
    Value<int>? startAt,
    Value<int?>? endAt,
  }) {
    return TrackingGapsCompanion(
      id: id ?? this.id,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (startAt.present) {
      map['start_at'] = Variable<int>(startAt.value);
    }
    if (endAt.present) {
      map['end_at'] = Variable<int>(endAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrackingGapsCompanion(')
          ..write('id: $id, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$PaidCheckDatabase extends GeneratedDatabase {
  _$PaidCheckDatabase(QueryExecutor e) : super(e);
  $PaidCheckDatabaseManager get managers => $PaidCheckDatabaseManager(this);
  late final $ScreenshotChecksTable screenshotChecks = $ScreenshotChecksTable(
    this,
  );
  late final $LedgerPaymentsTable ledgerPayments = $LedgerPaymentsTable(this);
  late final $UsedReceiptsTable usedReceipts = $UsedReceiptsTable(this);
  late final $ConflictsTable conflicts = $ConflictsTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $FreeUsageTable freeUsage = $FreeUsageTable(this);
  late final $TrackingGapsTable trackingGaps = $TrackingGapsTable(this);
  late final Index idxLedgerReceivedAt = Index(
    'idx_ledger_received_at',
    'CREATE INDEX idx_ledger_received_at ON ledger_payments (received_at)',
  );
  late final Index idxLedgerTid = Index(
    'idx_ledger_tid',
    'CREATE INDEX idx_ledger_tid ON ledger_payments (transaction_id)',
  );
  late final Index idxChecksImageSha = Index(
    'idx_checks_image_sha',
    'CREATE INDEX idx_checks_image_sha ON screenshot_checks (image_sha256)',
  );
  late final Index idxChecksStatus = Index(
    'idx_checks_status',
    'CREATE INDEX idx_checks_status ON screenshot_checks (status)',
  );
  late final Index idxChecksCreatedAt = Index(
    'idx_checks_created_at',
    'CREATE INDEX idx_checks_created_at ON screenshot_checks (created_at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    screenshotChecks,
    ledgerPayments,
    usedReceipts,
    conflicts,
    settings,
    freeUsage,
    trackingGaps,
    idxLedgerReceivedAt,
    idxLedgerTid,
    idxChecksImageSha,
    idxChecksStatus,
    idxChecksCreatedAt,
  ];
}

typedef $$ScreenshotChecksTableCreateCompanionBuilder =
    ScreenshotChecksCompanion Function({
      Value<int> id,
      required int createdAt,
      Value<int?> parentCheckId,
      Value<bool> counted,
      required String imageSha256,
      Value<String?> receiptNetwork,
      Value<String?> receiptTid,
      Value<int?> receiptAmountPaisa,
      Value<String?> receiptPayerName,
      Value<String?> receiptPayerDigits,
      Value<int?> receiptTime,
      Value<bool> fieldsEdited,
      required VerdictCode verdict,
      Value<String?> verdictReason,
      Value<bool> holdDispatch,
      Value<int?> matchedPaymentId,
      Value<String?> candidatePaymentIds,
      Value<CheckStatus> status,
      Value<String?> orderNote,
      required int lastEvaluatedAt,
    });
typedef $$ScreenshotChecksTableUpdateCompanionBuilder =
    ScreenshotChecksCompanion Function({
      Value<int> id,
      Value<int> createdAt,
      Value<int?> parentCheckId,
      Value<bool> counted,
      Value<String> imageSha256,
      Value<String?> receiptNetwork,
      Value<String?> receiptTid,
      Value<int?> receiptAmountPaisa,
      Value<String?> receiptPayerName,
      Value<String?> receiptPayerDigits,
      Value<int?> receiptTime,
      Value<bool> fieldsEdited,
      Value<VerdictCode> verdict,
      Value<String?> verdictReason,
      Value<bool> holdDispatch,
      Value<int?> matchedPaymentId,
      Value<String?> candidatePaymentIds,
      Value<CheckStatus> status,
      Value<String?> orderNote,
      Value<int> lastEvaluatedAt,
    });

final class $$ScreenshotChecksTableReferences
    extends
        BaseReferences<
          _$PaidCheckDatabase,
          $ScreenshotChecksTable,
          ScreenshotCheckRow
        > {
  $$ScreenshotChecksTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ScreenshotChecksTable _parentCheckIdTable(_$PaidCheckDatabase db) =>
      db.screenshotChecks.createAlias(
        'screenshot_checks__parent_check_id__screenshot_checks__id',
      );

  $$ScreenshotChecksTableProcessedTableManager? get parentCheckId {
    final $_column = $_itemColumn<int>('parent_check_id');
    if ($_column == null) return null;
    final manager = $$ScreenshotChecksTableTableManager(
      $_db,
      $_db.screenshotChecks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_parentCheckIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $LedgerPaymentsTable _matchedPaymentIdTable(_$PaidCheckDatabase db) =>
      db.ledgerPayments.createAlias(
        'screenshot_checks__matched_payment_id__ledger_payments__id',
      );

  $$LedgerPaymentsTableProcessedTableManager? get matchedPaymentId {
    final $_column = $_itemColumn<int>('matched_payment_id');
    if ($_column == null) return null;
    final manager = $$LedgerPaymentsTableTableManager(
      $_db,
      $_db.ledgerPayments,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_matchedPaymentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$LedgerPaymentsTable, List<LedgerPaymentRow>>
  _ledgerPaymentsRefsTable(_$PaidCheckDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.ledgerPayments,
        aliasName:
            'screenshot_checks__id__ledger_payments__claimed_by_check_id',
      );

  $$LedgerPaymentsTableProcessedTableManager get ledgerPaymentsRefs {
    final manager = $$LedgerPaymentsTableTableManager(
      $_db,
      $_db.ledgerPayments,
    ).filter((f) => f.claimedByCheckId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_ledgerPaymentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$UsedReceiptsTable, List<UsedReceiptRow>>
  _usedReceiptsRefsTable(_$PaidCheckDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.usedReceipts,
        aliasName: 'screenshot_checks__id__used_receipts__check_id',
      );

  $$UsedReceiptsTableProcessedTableManager get usedReceiptsRefs {
    final manager = $$UsedReceiptsTableTableManager(
      $_db,
      $_db.usedReceipts,
    ).filter((f) => f.checkId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_usedReceiptsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ConflictsTable, List<ConflictRow>>
  _conflictsAsATable(_$PaidCheckDatabase db) => MultiTypedResultKey.fromTable(
    db.conflicts,
    aliasName: 'screenshot_checks__id__conflicts__check_a_id',
  );

  $$ConflictsTableProcessedTableManager get conflictsAsA {
    final manager = $$ConflictsTableTableManager(
      $_db,
      $_db.conflicts,
    ).filter((f) => f.checkAId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_conflictsAsATable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ConflictsTable, List<ConflictRow>>
  _conflictsAsBTable(_$PaidCheckDatabase db) => MultiTypedResultKey.fromTable(
    db.conflicts,
    aliasName: 'screenshot_checks__id__conflicts__check_b_id',
  );

  $$ConflictsTableProcessedTableManager get conflictsAsB {
    final manager = $$ConflictsTableTableManager(
      $_db,
      $_db.conflicts,
    ).filter((f) => f.checkBId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_conflictsAsBTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ScreenshotChecksTableFilterComposer
    extends Composer<_$PaidCheckDatabase, $ScreenshotChecksTable> {
  $$ScreenshotChecksTableFilterComposer({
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

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get counted => $composableBuilder(
    column: $table.counted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imageSha256 => $composableBuilder(
    column: $table.imageSha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get receiptNetwork => $composableBuilder(
    column: $table.receiptNetwork,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get receiptTid => $composableBuilder(
    column: $table.receiptTid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receiptAmountPaisa => $composableBuilder(
    column: $table.receiptAmountPaisa,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get receiptPayerName => $composableBuilder(
    column: $table.receiptPayerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get receiptPayerDigits => $composableBuilder(
    column: $table.receiptPayerDigits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receiptTime => $composableBuilder(
    column: $table.receiptTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get fieldsEdited => $composableBuilder(
    column: $table.fieldsEdited,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<VerdictCode, VerdictCode, String>
  get verdict => $composableBuilder(
    column: $table.verdict,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get verdictReason => $composableBuilder(
    column: $table.verdictReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get holdDispatch => $composableBuilder(
    column: $table.holdDispatch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get candidatePaymentIds => $composableBuilder(
    column: $table.candidatePaymentIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CheckStatus, CheckStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get orderNote => $composableBuilder(
    column: $table.orderNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastEvaluatedAt => $composableBuilder(
    column: $table.lastEvaluatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ScreenshotChecksTableFilterComposer get parentCheckId {
    final $$ScreenshotChecksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentCheckId,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableFilterComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LedgerPaymentsTableFilterComposer get matchedPaymentId {
    final $$LedgerPaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.matchedPaymentId,
      referencedTable: $db.ledgerPayments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerPaymentsTableFilterComposer(
            $db: $db,
            $table: $db.ledgerPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> ledgerPaymentsRefs(
    Expression<bool> Function($$LedgerPaymentsTableFilterComposer f) f,
  ) {
    final $$LedgerPaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ledgerPayments,
      getReferencedColumn: (t) => t.claimedByCheckId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerPaymentsTableFilterComposer(
            $db: $db,
            $table: $db.ledgerPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> usedReceiptsRefs(
    Expression<bool> Function($$UsedReceiptsTableFilterComposer f) f,
  ) {
    final $$UsedReceiptsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.usedReceipts,
      getReferencedColumn: (t) => t.checkId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsedReceiptsTableFilterComposer(
            $db: $db,
            $table: $db.usedReceipts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> conflictsAsA(
    Expression<bool> Function($$ConflictsTableFilterComposer f) f,
  ) {
    final $$ConflictsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.conflicts,
      getReferencedColumn: (t) => t.checkAId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConflictsTableFilterComposer(
            $db: $db,
            $table: $db.conflicts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> conflictsAsB(
    Expression<bool> Function($$ConflictsTableFilterComposer f) f,
  ) {
    final $$ConflictsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.conflicts,
      getReferencedColumn: (t) => t.checkBId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConflictsTableFilterComposer(
            $db: $db,
            $table: $db.conflicts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ScreenshotChecksTableOrderingComposer
    extends Composer<_$PaidCheckDatabase, $ScreenshotChecksTable> {
  $$ScreenshotChecksTableOrderingComposer({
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

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get counted => $composableBuilder(
    column: $table.counted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imageSha256 => $composableBuilder(
    column: $table.imageSha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get receiptNetwork => $composableBuilder(
    column: $table.receiptNetwork,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get receiptTid => $composableBuilder(
    column: $table.receiptTid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receiptAmountPaisa => $composableBuilder(
    column: $table.receiptAmountPaisa,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get receiptPayerName => $composableBuilder(
    column: $table.receiptPayerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get receiptPayerDigits => $composableBuilder(
    column: $table.receiptPayerDigits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receiptTime => $composableBuilder(
    column: $table.receiptTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get fieldsEdited => $composableBuilder(
    column: $table.fieldsEdited,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verdict => $composableBuilder(
    column: $table.verdict,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verdictReason => $composableBuilder(
    column: $table.verdictReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get holdDispatch => $composableBuilder(
    column: $table.holdDispatch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get candidatePaymentIds => $composableBuilder(
    column: $table.candidatePaymentIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orderNote => $composableBuilder(
    column: $table.orderNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastEvaluatedAt => $composableBuilder(
    column: $table.lastEvaluatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ScreenshotChecksTableOrderingComposer get parentCheckId {
    final $$ScreenshotChecksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentCheckId,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableOrderingComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LedgerPaymentsTableOrderingComposer get matchedPaymentId {
    final $$LedgerPaymentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.matchedPaymentId,
      referencedTable: $db.ledgerPayments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerPaymentsTableOrderingComposer(
            $db: $db,
            $table: $db.ledgerPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScreenshotChecksTableAnnotationComposer
    extends Composer<_$PaidCheckDatabase, $ScreenshotChecksTable> {
  $$ScreenshotChecksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<bool> get counted =>
      $composableBuilder(column: $table.counted, builder: (column) => column);

  GeneratedColumn<String> get imageSha256 => $composableBuilder(
    column: $table.imageSha256,
    builder: (column) => column,
  );

  GeneratedColumn<String> get receiptNetwork => $composableBuilder(
    column: $table.receiptNetwork,
    builder: (column) => column,
  );

  GeneratedColumn<String> get receiptTid => $composableBuilder(
    column: $table.receiptTid,
    builder: (column) => column,
  );

  GeneratedColumn<int> get receiptAmountPaisa => $composableBuilder(
    column: $table.receiptAmountPaisa,
    builder: (column) => column,
  );

  GeneratedColumn<String> get receiptPayerName => $composableBuilder(
    column: $table.receiptPayerName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get receiptPayerDigits => $composableBuilder(
    column: $table.receiptPayerDigits,
    builder: (column) => column,
  );

  GeneratedColumn<int> get receiptTime => $composableBuilder(
    column: $table.receiptTime,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get fieldsEdited => $composableBuilder(
    column: $table.fieldsEdited,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<VerdictCode, String> get verdict =>
      $composableBuilder(column: $table.verdict, builder: (column) => column);

  GeneratedColumn<String> get verdictReason => $composableBuilder(
    column: $table.verdictReason,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get holdDispatch => $composableBuilder(
    column: $table.holdDispatch,
    builder: (column) => column,
  );

  GeneratedColumn<String> get candidatePaymentIds => $composableBuilder(
    column: $table.candidatePaymentIds,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<CheckStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get orderNote =>
      $composableBuilder(column: $table.orderNote, builder: (column) => column);

  GeneratedColumn<int> get lastEvaluatedAt => $composableBuilder(
    column: $table.lastEvaluatedAt,
    builder: (column) => column,
  );

  $$ScreenshotChecksTableAnnotationComposer get parentCheckId {
    final $$ScreenshotChecksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentCheckId,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableAnnotationComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LedgerPaymentsTableAnnotationComposer get matchedPaymentId {
    final $$LedgerPaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.matchedPaymentId,
      referencedTable: $db.ledgerPayments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerPaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.ledgerPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> ledgerPaymentsRefs<T extends Object>(
    Expression<T> Function($$LedgerPaymentsTableAnnotationComposer a) f,
  ) {
    final $$LedgerPaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ledgerPayments,
      getReferencedColumn: (t) => t.claimedByCheckId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerPaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.ledgerPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> usedReceiptsRefs<T extends Object>(
    Expression<T> Function($$UsedReceiptsTableAnnotationComposer a) f,
  ) {
    final $$UsedReceiptsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.usedReceipts,
      getReferencedColumn: (t) => t.checkId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsedReceiptsTableAnnotationComposer(
            $db: $db,
            $table: $db.usedReceipts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> conflictsAsA<T extends Object>(
    Expression<T> Function($$ConflictsTableAnnotationComposer a) f,
  ) {
    final $$ConflictsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.conflicts,
      getReferencedColumn: (t) => t.checkAId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConflictsTableAnnotationComposer(
            $db: $db,
            $table: $db.conflicts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> conflictsAsB<T extends Object>(
    Expression<T> Function($$ConflictsTableAnnotationComposer a) f,
  ) {
    final $$ConflictsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.conflicts,
      getReferencedColumn: (t) => t.checkBId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConflictsTableAnnotationComposer(
            $db: $db,
            $table: $db.conflicts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ScreenshotChecksTableTableManager
    extends
        RootTableManager<
          _$PaidCheckDatabase,
          $ScreenshotChecksTable,
          ScreenshotCheckRow,
          $$ScreenshotChecksTableFilterComposer,
          $$ScreenshotChecksTableOrderingComposer,
          $$ScreenshotChecksTableAnnotationComposer,
          $$ScreenshotChecksTableCreateCompanionBuilder,
          $$ScreenshotChecksTableUpdateCompanionBuilder,
          (ScreenshotCheckRow, $$ScreenshotChecksTableReferences),
          ScreenshotCheckRow,
          PrefetchHooks Function({
            bool parentCheckId,
            bool matchedPaymentId,
            bool ledgerPaymentsRefs,
            bool usedReceiptsRefs,
            bool conflictsAsA,
            bool conflictsAsB,
          })
        > {
  $$ScreenshotChecksTableTableManager(
    _$PaidCheckDatabase db,
    $ScreenshotChecksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScreenshotChecksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScreenshotChecksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScreenshotChecksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int?> parentCheckId = const Value.absent(),
                Value<bool> counted = const Value.absent(),
                Value<String> imageSha256 = const Value.absent(),
                Value<String?> receiptNetwork = const Value.absent(),
                Value<String?> receiptTid = const Value.absent(),
                Value<int?> receiptAmountPaisa = const Value.absent(),
                Value<String?> receiptPayerName = const Value.absent(),
                Value<String?> receiptPayerDigits = const Value.absent(),
                Value<int?> receiptTime = const Value.absent(),
                Value<bool> fieldsEdited = const Value.absent(),
                Value<VerdictCode> verdict = const Value.absent(),
                Value<String?> verdictReason = const Value.absent(),
                Value<bool> holdDispatch = const Value.absent(),
                Value<int?> matchedPaymentId = const Value.absent(),
                Value<String?> candidatePaymentIds = const Value.absent(),
                Value<CheckStatus> status = const Value.absent(),
                Value<String?> orderNote = const Value.absent(),
                Value<int> lastEvaluatedAt = const Value.absent(),
              }) => ScreenshotChecksCompanion(
                id: id,
                createdAt: createdAt,
                parentCheckId: parentCheckId,
                counted: counted,
                imageSha256: imageSha256,
                receiptNetwork: receiptNetwork,
                receiptTid: receiptTid,
                receiptAmountPaisa: receiptAmountPaisa,
                receiptPayerName: receiptPayerName,
                receiptPayerDigits: receiptPayerDigits,
                receiptTime: receiptTime,
                fieldsEdited: fieldsEdited,
                verdict: verdict,
                verdictReason: verdictReason,
                holdDispatch: holdDispatch,
                matchedPaymentId: matchedPaymentId,
                candidatePaymentIds: candidatePaymentIds,
                status: status,
                orderNote: orderNote,
                lastEvaluatedAt: lastEvaluatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int createdAt,
                Value<int?> parentCheckId = const Value.absent(),
                Value<bool> counted = const Value.absent(),
                required String imageSha256,
                Value<String?> receiptNetwork = const Value.absent(),
                Value<String?> receiptTid = const Value.absent(),
                Value<int?> receiptAmountPaisa = const Value.absent(),
                Value<String?> receiptPayerName = const Value.absent(),
                Value<String?> receiptPayerDigits = const Value.absent(),
                Value<int?> receiptTime = const Value.absent(),
                Value<bool> fieldsEdited = const Value.absent(),
                required VerdictCode verdict,
                Value<String?> verdictReason = const Value.absent(),
                Value<bool> holdDispatch = const Value.absent(),
                Value<int?> matchedPaymentId = const Value.absent(),
                Value<String?> candidatePaymentIds = const Value.absent(),
                Value<CheckStatus> status = const Value.absent(),
                Value<String?> orderNote = const Value.absent(),
                required int lastEvaluatedAt,
              }) => ScreenshotChecksCompanion.insert(
                id: id,
                createdAt: createdAt,
                parentCheckId: parentCheckId,
                counted: counted,
                imageSha256: imageSha256,
                receiptNetwork: receiptNetwork,
                receiptTid: receiptTid,
                receiptAmountPaisa: receiptAmountPaisa,
                receiptPayerName: receiptPayerName,
                receiptPayerDigits: receiptPayerDigits,
                receiptTime: receiptTime,
                fieldsEdited: fieldsEdited,
                verdict: verdict,
                verdictReason: verdictReason,
                holdDispatch: holdDispatch,
                matchedPaymentId: matchedPaymentId,
                candidatePaymentIds: candidatePaymentIds,
                status: status,
                orderNote: orderNote,
                lastEvaluatedAt: lastEvaluatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScreenshotChecksTable, ScreenshotCheckRow>(
                    table,
                  ),
                  $$ScreenshotChecksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                parentCheckId = false,
                matchedPaymentId = false,
                ledgerPaymentsRefs = false,
                usedReceiptsRefs = false,
                conflictsAsA = false,
                conflictsAsB = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (ledgerPaymentsRefs) db.ledgerPayments,
                    if (usedReceiptsRefs) db.usedReceipts,
                    if (conflictsAsA) db.conflicts,
                    if (conflictsAsB) db.conflicts,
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
                        if (parentCheckId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.parentCheckId,
                            referencedTable: $$ScreenshotChecksTableReferences
                                ._parentCheckIdTable(db),
                            referencedColumn: $$ScreenshotChecksTableReferences
                                ._parentCheckIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (matchedPaymentId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.matchedPaymentId,
                            referencedTable: $$ScreenshotChecksTableReferences
                                ._matchedPaymentIdTable(db),
                            referencedColumn: $$ScreenshotChecksTableReferences
                                ._matchedPaymentIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (ledgerPaymentsRefs)
                        await $_getPrefetchedData<
                          ScreenshotCheckRow,
                          $ScreenshotChecksTable,
                          LedgerPaymentRow
                        >(
                          currentTable: table,
                          referencedTable: $$ScreenshotChecksTableReferences
                              ._ledgerPaymentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ScreenshotChecksTableReferences(
                                db,
                                table,
                                p0,
                              ).ledgerPaymentsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.claimedByCheckId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (usedReceiptsRefs)
                        await $_getPrefetchedData<
                          ScreenshotCheckRow,
                          $ScreenshotChecksTable,
                          UsedReceiptRow
                        >(
                          currentTable: table,
                          referencedTable: $$ScreenshotChecksTableReferences
                              ._usedReceiptsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ScreenshotChecksTableReferences(
                                db,
                                table,
                                p0,
                              ).usedReceiptsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.checkId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (conflictsAsA)
                        await $_getPrefetchedData<
                          ScreenshotCheckRow,
                          $ScreenshotChecksTable,
                          ConflictRow
                        >(
                          currentTable: table,
                          referencedTable: $$ScreenshotChecksTableReferences
                              ._conflictsAsATable(db),
                          managerFromTypedResult: (p0) =>
                              $$ScreenshotChecksTableReferences(
                                db,
                                table,
                                p0,
                              ).conflictsAsA,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.checkAId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (conflictsAsB)
                        await $_getPrefetchedData<
                          ScreenshotCheckRow,
                          $ScreenshotChecksTable,
                          ConflictRow
                        >(
                          currentTable: table,
                          referencedTable: $$ScreenshotChecksTableReferences
                              ._conflictsAsBTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ScreenshotChecksTableReferences(
                                db,
                                table,
                                p0,
                              ).conflictsAsB,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.checkBId == item.id,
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

typedef $$ScreenshotChecksTableProcessedTableManager =
    ProcessedTableManager<
      _$PaidCheckDatabase,
      $ScreenshotChecksTable,
      ScreenshotCheckRow,
      $$ScreenshotChecksTableFilterComposer,
      $$ScreenshotChecksTableOrderingComposer,
      $$ScreenshotChecksTableAnnotationComposer,
      $$ScreenshotChecksTableCreateCompanionBuilder,
      $$ScreenshotChecksTableUpdateCompanionBuilder,
      (ScreenshotCheckRow, $$ScreenshotChecksTableReferences),
      ScreenshotCheckRow,
      PrefetchHooks Function({
        bool parentCheckId,
        bool matchedPaymentId,
        bool ledgerPaymentsRefs,
        bool usedReceiptsRefs,
        bool conflictsAsA,
        bool conflictsAsB,
      })
    >;
typedef $$LedgerPaymentsTableCreateCompanionBuilder =
    LedgerPaymentsCompanion Function({
      Value<int> id,
      required String sourcePackage,
      required PaymentNetwork network,
      required int amountPaisa,
      Value<String?> transactionId,
      Value<String?> senderName,
      Value<String?> senderDigits,
      required int receivedAt,
      required int ingestedAt,
      Value<PaymentStatus> status,
      Value<int?> claimedByCheckId,
      Value<int?> fulfilledAt,
      required String dedupeKey,
    });
typedef $$LedgerPaymentsTableUpdateCompanionBuilder =
    LedgerPaymentsCompanion Function({
      Value<int> id,
      Value<String> sourcePackage,
      Value<PaymentNetwork> network,
      Value<int> amountPaisa,
      Value<String?> transactionId,
      Value<String?> senderName,
      Value<String?> senderDigits,
      Value<int> receivedAt,
      Value<int> ingestedAt,
      Value<PaymentStatus> status,
      Value<int?> claimedByCheckId,
      Value<int?> fulfilledAt,
      Value<String> dedupeKey,
    });

final class $$LedgerPaymentsTableReferences
    extends
        BaseReferences<
          _$PaidCheckDatabase,
          $LedgerPaymentsTable,
          LedgerPaymentRow
        > {
  $$LedgerPaymentsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ScreenshotChecksTable _claimedByCheckIdTable(
    _$PaidCheckDatabase db,
  ) => db.screenshotChecks.createAlias(
    'ledger_payments__claimed_by_check_id__screenshot_checks__id',
  );

  $$ScreenshotChecksTableProcessedTableManager? get claimedByCheckId {
    final $_column = $_itemColumn<int>('claimed_by_check_id');
    if ($_column == null) return null;
    final manager = $$ScreenshotChecksTableTableManager(
      $_db,
      $_db.screenshotChecks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_claimedByCheckIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ScreenshotChecksTable, List<ScreenshotCheckRow>>
  _screenshotChecksRefsTable(_$PaidCheckDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.screenshotChecks,
        aliasName: 'ledger_payments__id__screenshot_checks__matched_payment_id',
      );

  $$ScreenshotChecksTableProcessedTableManager get screenshotChecksRefs {
    final manager = $$ScreenshotChecksTableTableManager(
      $_db,
      $_db.screenshotChecks,
    ).filter((f) => f.matchedPaymentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _screenshotChecksRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ConflictsTable, List<ConflictRow>>
  _conflictsRefsTable(_$PaidCheckDatabase db) => MultiTypedResultKey.fromTable(
    db.conflicts,
    aliasName: 'ledger_payments__id__conflicts__payment_id',
  );

  $$ConflictsTableProcessedTableManager get conflictsRefs {
    final manager = $$ConflictsTableTableManager(
      $_db,
      $_db.conflicts,
    ).filter((f) => f.paymentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_conflictsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$LedgerPaymentsTableFilterComposer
    extends Composer<_$PaidCheckDatabase, $LedgerPaymentsTable> {
  $$LedgerPaymentsTableFilterComposer({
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

  ColumnFilters<String> get sourcePackage => $composableBuilder(
    column: $table.sourcePackage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PaymentNetwork, PaymentNetwork, String>
  get network => $composableBuilder(
    column: $table.network,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get amountPaisa => $composableBuilder(
    column: $table.amountPaisa,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transactionId => $composableBuilder(
    column: $table.transactionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senderName => $composableBuilder(
    column: $table.senderName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senderDigits => $composableBuilder(
    column: $table.senderDigits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ingestedAt => $composableBuilder(
    column: $table.ingestedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PaymentStatus, PaymentStatus, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get fulfilledAt => $composableBuilder(
    column: $table.fulfilledAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dedupeKey => $composableBuilder(
    column: $table.dedupeKey,
    builder: (column) => ColumnFilters(column),
  );

  $$ScreenshotChecksTableFilterComposer get claimedByCheckId {
    final $$ScreenshotChecksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.claimedByCheckId,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableFilterComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> screenshotChecksRefs(
    Expression<bool> Function($$ScreenshotChecksTableFilterComposer f) f,
  ) {
    final $$ScreenshotChecksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.matchedPaymentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableFilterComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> conflictsRefs(
    Expression<bool> Function($$ConflictsTableFilterComposer f) f,
  ) {
    final $$ConflictsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.conflicts,
      getReferencedColumn: (t) => t.paymentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConflictsTableFilterComposer(
            $db: $db,
            $table: $db.conflicts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LedgerPaymentsTableOrderingComposer
    extends Composer<_$PaidCheckDatabase, $LedgerPaymentsTable> {
  $$LedgerPaymentsTableOrderingComposer({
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

  ColumnOrderings<String> get sourcePackage => $composableBuilder(
    column: $table.sourcePackage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get network => $composableBuilder(
    column: $table.network,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaisa => $composableBuilder(
    column: $table.amountPaisa,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transactionId => $composableBuilder(
    column: $table.transactionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senderName => $composableBuilder(
    column: $table.senderName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senderDigits => $composableBuilder(
    column: $table.senderDigits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ingestedAt => $composableBuilder(
    column: $table.ingestedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fulfilledAt => $composableBuilder(
    column: $table.fulfilledAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dedupeKey => $composableBuilder(
    column: $table.dedupeKey,
    builder: (column) => ColumnOrderings(column),
  );

  $$ScreenshotChecksTableOrderingComposer get claimedByCheckId {
    final $$ScreenshotChecksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.claimedByCheckId,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableOrderingComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LedgerPaymentsTableAnnotationComposer
    extends Composer<_$PaidCheckDatabase, $LedgerPaymentsTable> {
  $$LedgerPaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourcePackage => $composableBuilder(
    column: $table.sourcePackage,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<PaymentNetwork, String> get network =>
      $composableBuilder(column: $table.network, builder: (column) => column);

  GeneratedColumn<int> get amountPaisa => $composableBuilder(
    column: $table.amountPaisa,
    builder: (column) => column,
  );

  GeneratedColumn<String> get transactionId => $composableBuilder(
    column: $table.transactionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get senderName => $composableBuilder(
    column: $table.senderName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get senderDigits => $composableBuilder(
    column: $table.senderDigits,
    builder: (column) => column,
  );

  GeneratedColumn<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ingestedAt => $composableBuilder(
    column: $table.ingestedAt,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<PaymentStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get fulfilledAt => $composableBuilder(
    column: $table.fulfilledAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dedupeKey =>
      $composableBuilder(column: $table.dedupeKey, builder: (column) => column);

  $$ScreenshotChecksTableAnnotationComposer get claimedByCheckId {
    final $$ScreenshotChecksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.claimedByCheckId,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableAnnotationComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> screenshotChecksRefs<T extends Object>(
    Expression<T> Function($$ScreenshotChecksTableAnnotationComposer a) f,
  ) {
    final $$ScreenshotChecksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.matchedPaymentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableAnnotationComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> conflictsRefs<T extends Object>(
    Expression<T> Function($$ConflictsTableAnnotationComposer a) f,
  ) {
    final $$ConflictsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.conflicts,
      getReferencedColumn: (t) => t.paymentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConflictsTableAnnotationComposer(
            $db: $db,
            $table: $db.conflicts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LedgerPaymentsTableTableManager
    extends
        RootTableManager<
          _$PaidCheckDatabase,
          $LedgerPaymentsTable,
          LedgerPaymentRow,
          $$LedgerPaymentsTableFilterComposer,
          $$LedgerPaymentsTableOrderingComposer,
          $$LedgerPaymentsTableAnnotationComposer,
          $$LedgerPaymentsTableCreateCompanionBuilder,
          $$LedgerPaymentsTableUpdateCompanionBuilder,
          (LedgerPaymentRow, $$LedgerPaymentsTableReferences),
          LedgerPaymentRow,
          PrefetchHooks Function({
            bool claimedByCheckId,
            bool screenshotChecksRefs,
            bool conflictsRefs,
          })
        > {
  $$LedgerPaymentsTableTableManager(
    _$PaidCheckDatabase db,
    $LedgerPaymentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LedgerPaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LedgerPaymentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LedgerPaymentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> sourcePackage = const Value.absent(),
                Value<PaymentNetwork> network = const Value.absent(),
                Value<int> amountPaisa = const Value.absent(),
                Value<String?> transactionId = const Value.absent(),
                Value<String?> senderName = const Value.absent(),
                Value<String?> senderDigits = const Value.absent(),
                Value<int> receivedAt = const Value.absent(),
                Value<int> ingestedAt = const Value.absent(),
                Value<PaymentStatus> status = const Value.absent(),
                Value<int?> claimedByCheckId = const Value.absent(),
                Value<int?> fulfilledAt = const Value.absent(),
                Value<String> dedupeKey = const Value.absent(),
              }) => LedgerPaymentsCompanion(
                id: id,
                sourcePackage: sourcePackage,
                network: network,
                amountPaisa: amountPaisa,
                transactionId: transactionId,
                senderName: senderName,
                senderDigits: senderDigits,
                receivedAt: receivedAt,
                ingestedAt: ingestedAt,
                status: status,
                claimedByCheckId: claimedByCheckId,
                fulfilledAt: fulfilledAt,
                dedupeKey: dedupeKey,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String sourcePackage,
                required PaymentNetwork network,
                required int amountPaisa,
                Value<String?> transactionId = const Value.absent(),
                Value<String?> senderName = const Value.absent(),
                Value<String?> senderDigits = const Value.absent(),
                required int receivedAt,
                required int ingestedAt,
                Value<PaymentStatus> status = const Value.absent(),
                Value<int?> claimedByCheckId = const Value.absent(),
                Value<int?> fulfilledAt = const Value.absent(),
                required String dedupeKey,
              }) => LedgerPaymentsCompanion.insert(
                id: id,
                sourcePackage: sourcePackage,
                network: network,
                amountPaisa: amountPaisa,
                transactionId: transactionId,
                senderName: senderName,
                senderDigits: senderDigits,
                receivedAt: receivedAt,
                ingestedAt: ingestedAt,
                status: status,
                claimedByCheckId: claimedByCheckId,
                fulfilledAt: fulfilledAt,
                dedupeKey: dedupeKey,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LedgerPaymentsTable, LedgerPaymentRow>(table),
                  $$LedgerPaymentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                claimedByCheckId = false,
                screenshotChecksRefs = false,
                conflictsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (screenshotChecksRefs) db.screenshotChecks,
                    if (conflictsRefs) db.conflicts,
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
                        if (claimedByCheckId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.claimedByCheckId,
                            referencedTable: $$LedgerPaymentsTableReferences
                                ._claimedByCheckIdTable(db),
                            referencedColumn: $$LedgerPaymentsTableReferences
                                ._claimedByCheckIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (screenshotChecksRefs)
                        await $_getPrefetchedData<
                          LedgerPaymentRow,
                          $LedgerPaymentsTable,
                          ScreenshotCheckRow
                        >(
                          currentTable: table,
                          referencedTable: $$LedgerPaymentsTableReferences
                              ._screenshotChecksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LedgerPaymentsTableReferences(
                                db,
                                table,
                                p0,
                              ).screenshotChecksRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.matchedPaymentId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (conflictsRefs)
                        await $_getPrefetchedData<
                          LedgerPaymentRow,
                          $LedgerPaymentsTable,
                          ConflictRow
                        >(
                          currentTable: table,
                          referencedTable: $$LedgerPaymentsTableReferences
                              ._conflictsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LedgerPaymentsTableReferences(
                                db,
                                table,
                                p0,
                              ).conflictsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.paymentId == item.id,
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

typedef $$LedgerPaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$PaidCheckDatabase,
      $LedgerPaymentsTable,
      LedgerPaymentRow,
      $$LedgerPaymentsTableFilterComposer,
      $$LedgerPaymentsTableOrderingComposer,
      $$LedgerPaymentsTableAnnotationComposer,
      $$LedgerPaymentsTableCreateCompanionBuilder,
      $$LedgerPaymentsTableUpdateCompanionBuilder,
      (LedgerPaymentRow, $$LedgerPaymentsTableReferences),
      LedgerPaymentRow,
      PrefetchHooks Function({
        bool claimedByCheckId,
        bool screenshotChecksRefs,
        bool conflictsRefs,
      })
    >;
typedef $$UsedReceiptsTableCreateCompanionBuilder =
    UsedReceiptsCompanion Function({
      required String receiptTid,
      required int checkId,
      required UsedReceiptSource source,
      required int usedAt,
      Value<int> rowid,
    });
typedef $$UsedReceiptsTableUpdateCompanionBuilder =
    UsedReceiptsCompanion Function({
      Value<String> receiptTid,
      Value<int> checkId,
      Value<UsedReceiptSource> source,
      Value<int> usedAt,
      Value<int> rowid,
    });

final class $$UsedReceiptsTableReferences
    extends
        BaseReferences<
          _$PaidCheckDatabase,
          $UsedReceiptsTable,
          UsedReceiptRow
        > {
  $$UsedReceiptsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ScreenshotChecksTable _checkIdTable(_$PaidCheckDatabase db) => db
      .screenshotChecks
      .createAlias('used_receipts__check_id__screenshot_checks__id');

  $$ScreenshotChecksTableProcessedTableManager get checkId {
    final $_column = $_itemColumn<int>('check_id')!;

    final manager = $$ScreenshotChecksTableTableManager(
      $_db,
      $_db.screenshotChecks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_checkIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$UsedReceiptsTableFilterComposer
    extends Composer<_$PaidCheckDatabase, $UsedReceiptsTable> {
  $$UsedReceiptsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get receiptTid => $composableBuilder(
    column: $table.receiptTid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<UsedReceiptSource, UsedReceiptSource, String>
  get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get usedAt => $composableBuilder(
    column: $table.usedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ScreenshotChecksTableFilterComposer get checkId {
    final $$ScreenshotChecksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.checkId,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableFilterComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UsedReceiptsTableOrderingComposer
    extends Composer<_$PaidCheckDatabase, $UsedReceiptsTable> {
  $$UsedReceiptsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get receiptTid => $composableBuilder(
    column: $table.receiptTid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get usedAt => $composableBuilder(
    column: $table.usedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ScreenshotChecksTableOrderingComposer get checkId {
    final $$ScreenshotChecksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.checkId,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableOrderingComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UsedReceiptsTableAnnotationComposer
    extends Composer<_$PaidCheckDatabase, $UsedReceiptsTable> {
  $$UsedReceiptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get receiptTid => $composableBuilder(
    column: $table.receiptTid,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<UsedReceiptSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get usedAt =>
      $composableBuilder(column: $table.usedAt, builder: (column) => column);

  $$ScreenshotChecksTableAnnotationComposer get checkId {
    final $$ScreenshotChecksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.checkId,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableAnnotationComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UsedReceiptsTableTableManager
    extends
        RootTableManager<
          _$PaidCheckDatabase,
          $UsedReceiptsTable,
          UsedReceiptRow,
          $$UsedReceiptsTableFilterComposer,
          $$UsedReceiptsTableOrderingComposer,
          $$UsedReceiptsTableAnnotationComposer,
          $$UsedReceiptsTableCreateCompanionBuilder,
          $$UsedReceiptsTableUpdateCompanionBuilder,
          (UsedReceiptRow, $$UsedReceiptsTableReferences),
          UsedReceiptRow,
          PrefetchHooks Function({bool checkId})
        > {
  $$UsedReceiptsTableTableManager(
    _$PaidCheckDatabase db,
    $UsedReceiptsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UsedReceiptsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UsedReceiptsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UsedReceiptsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> receiptTid = const Value.absent(),
                Value<int> checkId = const Value.absent(),
                Value<UsedReceiptSource> source = const Value.absent(),
                Value<int> usedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UsedReceiptsCompanion(
                receiptTid: receiptTid,
                checkId: checkId,
                source: source,
                usedAt: usedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String receiptTid,
                required int checkId,
                required UsedReceiptSource source,
                required int usedAt,
                Value<int> rowid = const Value.absent(),
              }) => UsedReceiptsCompanion.insert(
                receiptTid: receiptTid,
                checkId: checkId,
                source: source,
                usedAt: usedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UsedReceiptsTable, UsedReceiptRow>(table),
                  $$UsedReceiptsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({checkId = false}) {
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
                    if (checkId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.checkId,
                        referencedTable: $$UsedReceiptsTableReferences
                            ._checkIdTable(db),
                        referencedColumn: $$UsedReceiptsTableReferences
                            ._checkIdTable(db)
                            .id,
                      ) as T;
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

typedef $$UsedReceiptsTableProcessedTableManager =
    ProcessedTableManager<
      _$PaidCheckDatabase,
      $UsedReceiptsTable,
      UsedReceiptRow,
      $$UsedReceiptsTableFilterComposer,
      $$UsedReceiptsTableOrderingComposer,
      $$UsedReceiptsTableAnnotationComposer,
      $$UsedReceiptsTableCreateCompanionBuilder,
      $$UsedReceiptsTableUpdateCompanionBuilder,
      (UsedReceiptRow, $$UsedReceiptsTableReferences),
      UsedReceiptRow,
      PrefetchHooks Function({bool checkId})
    >;
typedef $$ConflictsTableCreateCompanionBuilder = ConflictsCompanion Function({
  Value<int> id,
  required int paymentId,
  required int checkAId,
  required int checkBId,
  required int createdAt,
  Value<int?> resolvedAt,
  Value<ConflictResolution?> resolution,
});
typedef $$ConflictsTableUpdateCompanionBuilder = ConflictsCompanion Function({
  Value<int> id,
  Value<int> paymentId,
  Value<int> checkAId,
  Value<int> checkBId,
  Value<int> createdAt,
  Value<int?> resolvedAt,
  Value<ConflictResolution?> resolution,
});

final class $$ConflictsTableReferences
    extends BaseReferences<_$PaidCheckDatabase, $ConflictsTable, ConflictRow> {
  $$ConflictsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LedgerPaymentsTable _paymentIdTable(_$PaidCheckDatabase db) => db
      .ledgerPayments
      .createAlias('conflicts__payment_id__ledger_payments__id');

  $$LedgerPaymentsTableProcessedTableManager get paymentId {
    final $_column = $_itemColumn<int>('payment_id')!;

    final manager = $$LedgerPaymentsTableTableManager(
      $_db,
      $_db.ledgerPayments,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_paymentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ScreenshotChecksTable _checkAIdTable(_$PaidCheckDatabase db) => db
      .screenshotChecks
      .createAlias('conflicts__check_a_id__screenshot_checks__id');

  $$ScreenshotChecksTableProcessedTableManager get checkAId {
    final $_column = $_itemColumn<int>('check_a_id')!;

    final manager = $$ScreenshotChecksTableTableManager(
      $_db,
      $_db.screenshotChecks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_checkAIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ScreenshotChecksTable _checkBIdTable(_$PaidCheckDatabase db) => db
      .screenshotChecks
      .createAlias('conflicts__check_b_id__screenshot_checks__id');

  $$ScreenshotChecksTableProcessedTableManager get checkBId {
    final $_column = $_itemColumn<int>('check_b_id')!;

    final manager = $$ScreenshotChecksTableTableManager(
      $_db,
      $_db.screenshotChecks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_checkBIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ConflictsTableFilterComposer
    extends Composer<_$PaidCheckDatabase, $ConflictsTable> {
  $$ConflictsTableFilterComposer({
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

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    ConflictResolution?,
    ConflictResolution,
    String
  >
  get resolution => $composableBuilder(
    column: $table.resolution,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  $$LedgerPaymentsTableFilterComposer get paymentId {
    final $$LedgerPaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentId,
      referencedTable: $db.ledgerPayments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerPaymentsTableFilterComposer(
            $db: $db,
            $table: $db.ledgerPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ScreenshotChecksTableFilterComposer get checkAId {
    final $$ScreenshotChecksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.checkAId,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableFilterComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ScreenshotChecksTableFilterComposer get checkBId {
    final $$ScreenshotChecksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.checkBId,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableFilterComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConflictsTableOrderingComposer
    extends Composer<_$PaidCheckDatabase, $ConflictsTable> {
  $$ConflictsTableOrderingComposer({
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

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resolution => $composableBuilder(
    column: $table.resolution,
    builder: (column) => ColumnOrderings(column),
  );

  $$LedgerPaymentsTableOrderingComposer get paymentId {
    final $$LedgerPaymentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentId,
      referencedTable: $db.ledgerPayments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerPaymentsTableOrderingComposer(
            $db: $db,
            $table: $db.ledgerPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ScreenshotChecksTableOrderingComposer get checkAId {
    final $$ScreenshotChecksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.checkAId,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableOrderingComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ScreenshotChecksTableOrderingComposer get checkBId {
    final $$ScreenshotChecksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.checkBId,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableOrderingComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConflictsTableAnnotationComposer
    extends Composer<_$PaidCheckDatabase, $ConflictsTable> {
  $$ConflictsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<ConflictResolution?, String>
  get resolution => $composableBuilder(
    column: $table.resolution,
    builder: (column) => column,
  );

  $$LedgerPaymentsTableAnnotationComposer get paymentId {
    final $$LedgerPaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentId,
      referencedTable: $db.ledgerPayments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerPaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.ledgerPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ScreenshotChecksTableAnnotationComposer get checkAId {
    final $$ScreenshotChecksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.checkAId,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableAnnotationComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ScreenshotChecksTableAnnotationComposer get checkBId {
    final $$ScreenshotChecksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.checkBId,
      referencedTable: $db.screenshotChecks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScreenshotChecksTableAnnotationComposer(
            $db: $db,
            $table: $db.screenshotChecks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConflictsTableTableManager
    extends
        RootTableManager<
          _$PaidCheckDatabase,
          $ConflictsTable,
          ConflictRow,
          $$ConflictsTableFilterComposer,
          $$ConflictsTableOrderingComposer,
          $$ConflictsTableAnnotationComposer,
          $$ConflictsTableCreateCompanionBuilder,
          $$ConflictsTableUpdateCompanionBuilder,
          (ConflictRow, $$ConflictsTableReferences),
          ConflictRow,
          PrefetchHooks Function({bool paymentId, bool checkAId, bool checkBId})
        > {
  $$ConflictsTableTableManager(_$PaidCheckDatabase db, $ConflictsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConflictsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConflictsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConflictsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> paymentId = const Value.absent(),
                Value<int> checkAId = const Value.absent(),
                Value<int> checkBId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int?> resolvedAt = const Value.absent(),
                Value<ConflictResolution?> resolution = const Value.absent(),
              }) => ConflictsCompanion(
                id: id,
                paymentId: paymentId,
                checkAId: checkAId,
                checkBId: checkBId,
                createdAt: createdAt,
                resolvedAt: resolvedAt,
                resolution: resolution,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int paymentId,
                required int checkAId,
                required int checkBId,
                required int createdAt,
                Value<int?> resolvedAt = const Value.absent(),
                Value<ConflictResolution?> resolution = const Value.absent(),
              }) => ConflictsCompanion.insert(
                id: id,
                paymentId: paymentId,
                checkAId: checkAId,
                checkBId: checkBId,
                createdAt: createdAt,
                resolvedAt: resolvedAt,
                resolution: resolution,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConflictsTable, ConflictRow>(table),
                  $$ConflictsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({paymentId = false, checkAId = false, checkBId = false}) {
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
                        if (paymentId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.paymentId,
                            referencedTable: $$ConflictsTableReferences
                                ._paymentIdTable(db),
                            referencedColumn: $$ConflictsTableReferences
                                ._paymentIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (checkAId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.checkAId,
                            referencedTable: $$ConflictsTableReferences
                                ._checkAIdTable(db),
                            referencedColumn: $$ConflictsTableReferences
                                ._checkAIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (checkBId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.checkBId,
                            referencedTable: $$ConflictsTableReferences
                                ._checkBIdTable(db),
                            referencedColumn: $$ConflictsTableReferences
                                ._checkBIdTable(db)
                                .id,
                          ) as T;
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

typedef $$ConflictsTableProcessedTableManager =
    ProcessedTableManager<
      _$PaidCheckDatabase,
      $ConflictsTable,
      ConflictRow,
      $$ConflictsTableFilterComposer,
      $$ConflictsTableOrderingComposer,
      $$ConflictsTableAnnotationComposer,
      $$ConflictsTableCreateCompanionBuilder,
      $$ConflictsTableUpdateCompanionBuilder,
      (ConflictRow, $$ConflictsTableReferences),
      ConflictRow,
      PrefetchHooks Function({bool paymentId, bool checkAId, bool checkBId})
    >;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer
    extends Composer<_$PaidCheckDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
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
}

class $$SettingsTableOrderingComposer
    extends Composer<_$PaidCheckDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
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
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$PaidCheckDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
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
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$PaidCheckDatabase,
          $SettingsTable,
          SettingRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$PaidCheckDatabase, $SettingsTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$PaidCheckDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, SettingRow>(table),
                  BaseReferences<
                    _$PaidCheckDatabase,
                    $SettingsTable,
                    SettingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$PaidCheckDatabase,
      $SettingsTable,
      SettingRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (
        SettingRow,
        BaseReferences<_$PaidCheckDatabase, $SettingsTable, SettingRow>,
      ),
      SettingRow,
      PrefetchHooks Function()
    >;
typedef $$FreeUsageTableCreateCompanionBuilder = FreeUsageCompanion Function({
  Value<int> weekStart,
  Value<int> used,
});
typedef $$FreeUsageTableUpdateCompanionBuilder = FreeUsageCompanion Function({
  Value<int> weekStart,
  Value<int> used,
});

class $$FreeUsageTableFilterComposer
    extends Composer<_$PaidCheckDatabase, $FreeUsageTable> {
  $$FreeUsageTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get weekStart => $composableBuilder(
    column: $table.weekStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get used => $composableBuilder(
    column: $table.used,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FreeUsageTableOrderingComposer
    extends Composer<_$PaidCheckDatabase, $FreeUsageTable> {
  $$FreeUsageTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get weekStart => $composableBuilder(
    column: $table.weekStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get used => $composableBuilder(
    column: $table.used,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FreeUsageTableAnnotationComposer
    extends Composer<_$PaidCheckDatabase, $FreeUsageTable> {
  $$FreeUsageTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get weekStart =>
      $composableBuilder(column: $table.weekStart, builder: (column) => column);

  GeneratedColumn<int> get used =>
      $composableBuilder(column: $table.used, builder: (column) => column);
}

class $$FreeUsageTableTableManager
    extends
        RootTableManager<
          _$PaidCheckDatabase,
          $FreeUsageTable,
          FreeUsageRow,
          $$FreeUsageTableFilterComposer,
          $$FreeUsageTableOrderingComposer,
          $$FreeUsageTableAnnotationComposer,
          $$FreeUsageTableCreateCompanionBuilder,
          $$FreeUsageTableUpdateCompanionBuilder,
          (
            FreeUsageRow,
            BaseReferences<_$PaidCheckDatabase, $FreeUsageTable, FreeUsageRow>,
          ),
          FreeUsageRow,
          PrefetchHooks Function()
        > {
  $$FreeUsageTableTableManager(_$PaidCheckDatabase db, $FreeUsageTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FreeUsageTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FreeUsageTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FreeUsageTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> weekStart = const Value.absent(),
            Value<int> used = const Value.absent(),
          }) => FreeUsageCompanion(weekStart: weekStart, used: used),
          createCompanionCallback: ({
            Value<int> weekStart = const Value.absent(),
            Value<int> used = const Value.absent(),
          }) => FreeUsageCompanion.insert(weekStart: weekStart, used: used),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FreeUsageTable, FreeUsageRow>(table),
                  BaseReferences<
                    _$PaidCheckDatabase,
                    $FreeUsageTable,
                    FreeUsageRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FreeUsageTableProcessedTableManager =
    ProcessedTableManager<
      _$PaidCheckDatabase,
      $FreeUsageTable,
      FreeUsageRow,
      $$FreeUsageTableFilterComposer,
      $$FreeUsageTableOrderingComposer,
      $$FreeUsageTableAnnotationComposer,
      $$FreeUsageTableCreateCompanionBuilder,
      $$FreeUsageTableUpdateCompanionBuilder,
      (
        FreeUsageRow,
        BaseReferences<_$PaidCheckDatabase, $FreeUsageTable, FreeUsageRow>,
      ),
      FreeUsageRow,
      PrefetchHooks Function()
    >;
typedef $$TrackingGapsTableCreateCompanionBuilder =
    TrackingGapsCompanion Function({
      Value<int> id,
      required int startAt,
      Value<int?> endAt,
    });
typedef $$TrackingGapsTableUpdateCompanionBuilder =
    TrackingGapsCompanion Function({
      Value<int> id,
      Value<int> startAt,
      Value<int?> endAt,
    });

class $$TrackingGapsTableFilterComposer
    extends Composer<_$PaidCheckDatabase, $TrackingGapsTable> {
  $$TrackingGapsTableFilterComposer({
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

  ColumnFilters<int> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endAt => $composableBuilder(
    column: $table.endAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TrackingGapsTableOrderingComposer
    extends Composer<_$PaidCheckDatabase, $TrackingGapsTable> {
  $$TrackingGapsTableOrderingComposer({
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

  ColumnOrderings<int> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endAt => $composableBuilder(
    column: $table.endAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TrackingGapsTableAnnotationComposer
    extends Composer<_$PaidCheckDatabase, $TrackingGapsTable> {
  $$TrackingGapsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get startAt =>
      $composableBuilder(column: $table.startAt, builder: (column) => column);

  GeneratedColumn<int> get endAt =>
      $composableBuilder(column: $table.endAt, builder: (column) => column);
}

class $$TrackingGapsTableTableManager
    extends
        RootTableManager<
          _$PaidCheckDatabase,
          $TrackingGapsTable,
          TrackingGapRow,
          $$TrackingGapsTableFilterComposer,
          $$TrackingGapsTableOrderingComposer,
          $$TrackingGapsTableAnnotationComposer,
          $$TrackingGapsTableCreateCompanionBuilder,
          $$TrackingGapsTableUpdateCompanionBuilder,
          (
            TrackingGapRow,
            BaseReferences<
              _$PaidCheckDatabase,
              $TrackingGapsTable,
              TrackingGapRow
            >,
          ),
          TrackingGapRow,
          PrefetchHooks Function()
        > {
  $$TrackingGapsTableTableManager(
    _$PaidCheckDatabase db,
    $TrackingGapsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrackingGapsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrackingGapsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrackingGapsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> startAt = const Value.absent(),
            Value<int?> endAt = const Value.absent(),
          }) => TrackingGapsCompanion(id: id, startAt: startAt, endAt: endAt),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int startAt,
                Value<int?> endAt = const Value.absent(),
              }) => TrackingGapsCompanion.insert(
                id: id,
                startAt: startAt,
                endAt: endAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TrackingGapsTable, TrackingGapRow>(table),
                  BaseReferences<
                    _$PaidCheckDatabase,
                    $TrackingGapsTable,
                    TrackingGapRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TrackingGapsTableProcessedTableManager =
    ProcessedTableManager<
      _$PaidCheckDatabase,
      $TrackingGapsTable,
      TrackingGapRow,
      $$TrackingGapsTableFilterComposer,
      $$TrackingGapsTableOrderingComposer,
      $$TrackingGapsTableAnnotationComposer,
      $$TrackingGapsTableCreateCompanionBuilder,
      $$TrackingGapsTableUpdateCompanionBuilder,
      (
        TrackingGapRow,
        BaseReferences<_$PaidCheckDatabase, $TrackingGapsTable, TrackingGapRow>,
      ),
      TrackingGapRow,
      PrefetchHooks Function()
    >;

class $PaidCheckDatabaseManager {
  final _$PaidCheckDatabase _db;
  $PaidCheckDatabaseManager(this._db);
  $$ScreenshotChecksTableTableManager get screenshotChecks =>
      $$ScreenshotChecksTableTableManager(_db, _db.screenshotChecks);
  $$LedgerPaymentsTableTableManager get ledgerPayments =>
      $$LedgerPaymentsTableTableManager(_db, _db.ledgerPayments);
  $$UsedReceiptsTableTableManager get usedReceipts =>
      $$UsedReceiptsTableTableManager(_db, _db.usedReceipts);
  $$ConflictsTableTableManager get conflicts =>
      $$ConflictsTableTableManager(_db, _db.conflicts);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
  $$FreeUsageTableTableManager get freeUsage =>
      $$FreeUsageTableTableManager(_db, _db.freeUsage);
  $$TrackingGapsTableTableManager get trackingGaps =>
      $$TrackingGapsTableTableManager(_db, _db.trackingGaps);
}
