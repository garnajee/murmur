import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class Transcriptions extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get rawText => text()();

  TextColumn get cleanedText => text()();

  TextColumn get source => text().withDefault(const Constant('playground'))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(tables: [Transcriptions])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  Future<int> saveTranscription({
    required String raw,
    required String cleaned,
    String source = 'playground',
  }) {
    return into(transcriptions).insert(
      TranscriptionsCompanion.insert(
        rawText: raw,
        cleanedText: cleaned,
        source: Value(source),
      ),
    );
  }

  Stream<List<Transcription>> watchRecent({int limit = 10}) {
    return (select(transcriptions)
          ..orderBy([(row) => OrderingTerm.desc(row.createdAt)])
          ..limit(limit))
        .watch();
  }

  Future<void> clearHistory() => delete(transcriptions).go();
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationSupportDirectory();
    final file = File(path.join(directory.path, 'cleanvoice.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final recentTranscriptionsProvider = StreamProvider<List<Transcription>>((ref) {
  return ref.watch(appDatabaseProvider).watchRecent();
});
