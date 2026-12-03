import 'package:pokedex_flutter/core/database/app_database.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/achievement.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_result.dart';
import 'package:pokedex_flutter/features/trivia/domain/repositories/trivia_repository.dart';
import 'package:pokedex_flutter/features/trivia/domain/services/trivia_scoring.dart';
import 'package:pokedex_flutter/features/trivia/domain/trivia_rules.dart';
import 'package:pokedex_flutter/features/trivia/data/local/trivia_dao.dart';

class TriviaRepositoryImpl implements TriviaRepository {
  TriviaRepositoryImpl(this._dao);
  final TriviaDao _dao;

  @override
  Future<int> saveGame(CompletedTriviaGame game) async {
    final result = game.result;
    if (result.score != TriviaScoring.totalScore(game.answers)) {
      throw ArgumentError('Score does not match answers.');
    }
    return _dao.saveGame(
      TriviaResultsTableCompanion.insert(
        score: result.score,
        correctAnswers: result.correctAnswers,
        totalQuestions: result.totalQuestions,
        durationMs: result.durationMs,
        playedAt: result.playedAt,
      ),
      (id) => [
        for (final answer in game.answers)
          TriviaAnswersTableCompanion.insert(
            resultId: id,
            pokemonId: answer.pokemonId,
            correct: answer.correct,
            responseMs: answer.responseMs,
          ),
      ],
    );
  }

  @override
  Stream<List<TriviaResult>> watchRanking({
    int limit = TriviaRules.rankingLimit,
  }) => _dao
      .watchRanking(limit)
      .map(
        (rows) => List.unmodifiable(
          rows.map(
            (row) => TriviaResult(
              id: row.id,
              score: row.score,
              correctAnswers: row.correctAnswers,
              totalQuestions: row.totalQuestions,
              durationMs: row.durationMs,
              playedAt: row.playedAt,
            ),
          ),
        ),
      );

  @override
  Future<int> countCompletedGames() => _dao.countCompletedGames();

  @override
  Stream<List<Achievement>> watchAchievements() => _dao.watchAchievements().map(
    (rows) => List.unmodifiable([
      for (final row in rows)
        for (final key in AchievementKey.values)
          if (key.name == row.key)
            Achievement(key: key, unlockedAt: row.unlockedAt),
    ]),
  );

  @override
  Future<void> unlockAchievements(
    Set<AchievementKey> keys, {
    required DateTime unlockedAt,
  }) => _dao.unlockAchievements([
    for (final key in keys)
      AchievementsTableCompanion.insert(key: key.name, unlockedAt: unlockedAt),
  ]);
}
