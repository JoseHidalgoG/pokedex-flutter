import 'package:drift/drift.dart';
import 'package:pokedex_flutter/core/database/app_database.dart';

class TriviaDao {
  TriviaDao(this._db);
  final AppDatabase _db;

  Future<int> saveGame(
    TriviaResultsTableCompanion result,
    List<TriviaAnswersTableCompanion> Function(int) answers,
  ) => _db.transaction(() async {
    final id = await _db.into(_db.triviaResultsTable).insert(result);
    await _db.batch((batch) {
      batch.insertAll(_db.triviaAnswersTable, answers(id));
    });
    return id;
  });

  Stream<List<TriviaResultRow>> watchRanking(int limit) {
    if (limit <= 0) throw ArgumentError.value(limit, 'limit');
    return (_db.select(_db.triviaResultsTable)
          ..orderBy([
            (t) => OrderingTerm.desc(t.score),
            (t) => OrderingTerm.asc(t.durationMs),
            (t) => OrderingTerm.asc(t.id),
          ])
          ..limit(limit))
        .watch();
  }

  Future<int> countCompletedGames() async {
    final count = _db.triviaResultsTable.id.count();
    final query = _db.selectOnly(_db.triviaResultsTable)..addColumns([count]);
    return (await query.getSingle()).read(count)!;
  }

  Stream<List<AchievementRow>> watchAchievements() =>
      (_db.select(_db.achievementsTable)..orderBy([
            (t) => OrderingTerm.asc(t.unlockedAt),
            (t) => OrderingTerm.asc(t.key),
          ]))
          .watch();

  Future<void> unlockAchievements(List<AchievementsTableCompanion> rows) async {
    if (rows.isEmpty) return;
    await _db.batch((batch) {
      batch.insertAll(
        _db.achievementsTable,
        rows,
        mode: InsertMode.insertOrIgnore,
      );
    });
  }
}
