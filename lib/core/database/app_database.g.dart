// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $TranscriptionsTable extends Transcriptions
    with TableInfo<$TranscriptionsTable, Transcription> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TranscriptionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _rawTextMeta =
      const VerificationMeta('rawText');
  @override
  late final GeneratedColumn<String> rawText = GeneratedColumn<String>(
      'raw_text', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _cleanedTextMeta =
      const VerificationMeta('cleanedText');
  @override
  late final GeneratedColumn<String> cleanedText = GeneratedColumn<String>(
      'cleaned_text', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
      'source', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('playground'));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, rawText, cleanedText, source, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transcriptions';
  @override
  VerificationContext validateIntegrity(Insertable<Transcription> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('raw_text')) {
      context.handle(_rawTextMeta,
          rawText.isAcceptableOrUnknown(data['raw_text']!, _rawTextMeta));
    } else if (isInserting) {
      context.missing(_rawTextMeta);
    }
    if (data.containsKey('cleaned_text')) {
      context.handle(
          _cleanedTextMeta,
          cleanedText.isAcceptableOrUnknown(
              data['cleaned_text']!, _cleanedTextMeta));
    } else if (isInserting) {
      context.missing(_cleanedTextMeta);
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta,
          source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Transcription map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Transcription(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      rawText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}raw_text'])!,
      cleanedText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cleaned_text'])!,
      source: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $TranscriptionsTable createAlias(String alias) {
    return $TranscriptionsTable(attachedDatabase, alias);
  }
}

class Transcription extends DataClass implements Insertable<Transcription> {
  final int id;
  final String rawText;
  final String cleanedText;
  final String source;
  final DateTime createdAt;
  const Transcription(
      {required this.id,
      required this.rawText,
      required this.cleanedText,
      required this.source,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['raw_text'] = Variable<String>(rawText);
    map['cleaned_text'] = Variable<String>(cleanedText);
    map['source'] = Variable<String>(source);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  TranscriptionsCompanion toCompanion(bool nullToAbsent) {
    return TranscriptionsCompanion(
      id: Value(id),
      rawText: Value(rawText),
      cleanedText: Value(cleanedText),
      source: Value(source),
      createdAt: Value(createdAt),
    );
  }

  factory Transcription.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Transcription(
      id: serializer.fromJson<int>(json['id']),
      rawText: serializer.fromJson<String>(json['rawText']),
      cleanedText: serializer.fromJson<String>(json['cleanedText']),
      source: serializer.fromJson<String>(json['source']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'rawText': serializer.toJson<String>(rawText),
      'cleanedText': serializer.toJson<String>(cleanedText),
      'source': serializer.toJson<String>(source),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Transcription copyWith(
          {int? id,
          String? rawText,
          String? cleanedText,
          String? source,
          DateTime? createdAt}) =>
      Transcription(
        id: id ?? this.id,
        rawText: rawText ?? this.rawText,
        cleanedText: cleanedText ?? this.cleanedText,
        source: source ?? this.source,
        createdAt: createdAt ?? this.createdAt,
      );
  Transcription copyWithCompanion(TranscriptionsCompanion data) {
    return Transcription(
      id: data.id.present ? data.id.value : this.id,
      rawText: data.rawText.present ? data.rawText.value : this.rawText,
      cleanedText:
          data.cleanedText.present ? data.cleanedText.value : this.cleanedText,
      source: data.source.present ? data.source.value : this.source,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Transcription(')
          ..write('id: $id, ')
          ..write('rawText: $rawText, ')
          ..write('cleanedText: $cleanedText, ')
          ..write('source: $source, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, rawText, cleanedText, source, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Transcription &&
          other.id == this.id &&
          other.rawText == this.rawText &&
          other.cleanedText == this.cleanedText &&
          other.source == this.source &&
          other.createdAt == this.createdAt);
}

class TranscriptionsCompanion extends UpdateCompanion<Transcription> {
  final Value<int> id;
  final Value<String> rawText;
  final Value<String> cleanedText;
  final Value<String> source;
  final Value<DateTime> createdAt;
  const TranscriptionsCompanion({
    this.id = const Value.absent(),
    this.rawText = const Value.absent(),
    this.cleanedText = const Value.absent(),
    this.source = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  TranscriptionsCompanion.insert({
    this.id = const Value.absent(),
    required String rawText,
    required String cleanedText,
    this.source = const Value.absent(),
    this.createdAt = const Value.absent(),
  })  : rawText = Value(rawText),
        cleanedText = Value(cleanedText);
  static Insertable<Transcription> custom({
    Expression<int>? id,
    Expression<String>? rawText,
    Expression<String>? cleanedText,
    Expression<String>? source,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (rawText != null) 'raw_text': rawText,
      if (cleanedText != null) 'cleaned_text': cleanedText,
      if (source != null) 'source': source,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  TranscriptionsCompanion copyWith(
      {Value<int>? id,
      Value<String>? rawText,
      Value<String>? cleanedText,
      Value<String>? source,
      Value<DateTime>? createdAt}) {
    return TranscriptionsCompanion(
      id: id ?? this.id,
      rawText: rawText ?? this.rawText,
      cleanedText: cleanedText ?? this.cleanedText,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (rawText.present) {
      map['raw_text'] = Variable<String>(rawText.value);
    }
    if (cleanedText.present) {
      map['cleaned_text'] = Variable<String>(cleanedText.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TranscriptionsCompanion(')
          ..write('id: $id, ')
          ..write('rawText: $rawText, ')
          ..write('cleanedText: $cleanedText, ')
          ..write('source: $source, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $TranscriptionsTable transcriptions = $TranscriptionsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [transcriptions];
}

typedef $$TranscriptionsTableCreateCompanionBuilder = TranscriptionsCompanion
    Function({
  Value<int> id,
  required String rawText,
  required String cleanedText,
  Value<String> source,
  Value<DateTime> createdAt,
});
typedef $$TranscriptionsTableUpdateCompanionBuilder = TranscriptionsCompanion
    Function({
  Value<int> id,
  Value<String> rawText,
  Value<String> cleanedText,
  Value<String> source,
  Value<DateTime> createdAt,
});

class $$TranscriptionsTableFilterComposer
    extends Composer<_$AppDatabase, $TranscriptionsTable> {
  $$TranscriptionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rawText => $composableBuilder(
      column: $table.rawText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cleanedText => $composableBuilder(
      column: $table.cleanedText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$TranscriptionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TranscriptionsTable> {
  $$TranscriptionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rawText => $composableBuilder(
      column: $table.rawText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cleanedText => $composableBuilder(
      column: $table.cleanedText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$TranscriptionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TranscriptionsTable> {
  $$TranscriptionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get rawText =>
      $composableBuilder(column: $table.rawText, builder: (column) => column);

  GeneratedColumn<String> get cleanedText => $composableBuilder(
      column: $table.cleanedText, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$TranscriptionsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $TranscriptionsTable,
    Transcription,
    $$TranscriptionsTableFilterComposer,
    $$TranscriptionsTableOrderingComposer,
    $$TranscriptionsTableAnnotationComposer,
    $$TranscriptionsTableCreateCompanionBuilder,
    $$TranscriptionsTableUpdateCompanionBuilder,
    (
      Transcription,
      BaseReferences<_$AppDatabase, $TranscriptionsTable, Transcription>
    ),
    Transcription,
    PrefetchHooks Function()> {
  $$TranscriptionsTableTableManager(
      _$AppDatabase db, $TranscriptionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TranscriptionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TranscriptionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TranscriptionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> rawText = const Value.absent(),
            Value<String> cleanedText = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              TranscriptionsCompanion(
            id: id,
            rawText: rawText,
            cleanedText: cleanedText,
            source: source,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String rawText,
            required String cleanedText,
            Value<String> source = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              TranscriptionsCompanion.insert(
            id: id,
            rawText: rawText,
            cleanedText: cleanedText,
            source: source,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$TranscriptionsTable, Transcription>(table),
                    BaseReferences<_$AppDatabase, $TranscriptionsTable,
                        Transcription>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$TranscriptionsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $TranscriptionsTable,
    Transcription,
    $$TranscriptionsTableFilterComposer,
    $$TranscriptionsTableOrderingComposer,
    $$TranscriptionsTableAnnotationComposer,
    $$TranscriptionsTableCreateCompanionBuilder,
    $$TranscriptionsTableUpdateCompanionBuilder,
    (
      Transcription,
      BaseReferences<_$AppDatabase, $TranscriptionsTable, Transcription>
    ),
    Transcription,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$TranscriptionsTableTableManager get transcriptions =>
      $$TranscriptionsTableTableManager(_db, _db.transcriptions);
}
