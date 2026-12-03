import 'package:pokedex_flutter/features/trivia/domain/entities/achievement.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_result.dart';
import 'package:pokedex_flutter/features/trivia/domain/trivia_rules.dart';

abstract interface class TriviaRepository {
  Future<int> saveGame(CompletedTriviaGame game);

  Stream<List<TriviaResult>> watchRanking({
    int limit = TriviaRules.rankingLimit,
  });

  Future<int> countCompletedGames();

  Stream<List<Achievement>> watchAchievements();

  Future<void> unlockAchievements(
    Set<AchievementKey> keys, {
    required DateTime unlockedAt,
  });
}
