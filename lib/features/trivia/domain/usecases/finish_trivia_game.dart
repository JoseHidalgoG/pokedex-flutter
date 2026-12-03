import 'package:pokedex_flutter/features/trivia/domain/entities/achievement.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_result.dart';
import 'package:pokedex_flutter/features/trivia/domain/repositories/trivia_repository.dart';
import 'package:pokedex_flutter/features/trivia/domain/services/achievement_evaluator.dart';

class FinishTriviaGame {
  const FinishTriviaGame(this._repository);
  final TriviaRepository _repository;

  Future<int> save(CompletedTriviaGame game) => _repository.saveGame(game);

  Future<Set<AchievementKey>> evaluateAndUnlock(
    CompletedTriviaGame game,
  ) async {
    final count = await _repository.countCompletedGames();
    final existing = await _repository.watchAchievements().first;
    final keys = AchievementEvaluator.evaluate(
      game: game,
      completedGames: count,
      alreadyUnlocked: existing.map((a) => a.key).toSet(),
    );
    if (keys.isNotEmpty) {
      await _repository.unlockAchievements(
        keys,
        unlockedAt: game.result.playedAt,
      );
    }
    return keys;
  }
}
