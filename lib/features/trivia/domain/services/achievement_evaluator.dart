import 'package:pokedex_flutter/features/trivia/domain/entities/achievement.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_result.dart';
import 'package:pokedex_flutter/features/trivia/domain/trivia_rules.dart';

abstract final class AchievementEvaluator {
  static Set<AchievementKey> evaluate({
    required CompletedTriviaGame game,
    required int completedGames,
    Set<AchievementKey> alreadyUnlocked = const {},
  }) {
    if (completedGames < 1) {
      throw ArgumentError.value(completedGames, 'completedGames');
    }
    var streak = 0;
    var hasStreak = false;
    for (final answer in game.answers) {
      streak = answer.correct ? streak + 1 : 0;
      if (streak >= 5) hasStreak = true;
    }
    return Set.unmodifiable(
      {
        AchievementKey.firstGame,
        if (hasStreak) AchievementKey.streakOfFive,
        if (game.result.correctAnswers == TriviaRules.questionsPerGame)
          AchievementKey.perfectGame,
        if (game.answers.any((a) => a.correct && a.responseMs < 3000))
          AchievementKey.lightningAnswer,
        if (completedGames >= 10) AchievementKey.tenGames,
        if (game.result.score >= 2000) AchievementKey.twoThousandPoints,
      }.difference(alreadyUnlocked),
    );
  }
}
