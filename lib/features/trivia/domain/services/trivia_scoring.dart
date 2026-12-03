import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_answer.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_result.dart';
import 'package:pokedex_flutter/features/trivia/domain/trivia_rules.dart';

abstract final class TriviaScoring {
  static int pointsFor(TriviaAnswer answer) {
    if (!answer.correct) return 0;
    final remainingMs =
        TriviaRules.questionTime.inMilliseconds - answer.responseMs;
    return TriviaRules.pointsPerCorrectAnswer +
        (remainingMs ~/ 1000) * TriviaRules.pointsPerRemainingSecond;
  }

  static int totalScore(Iterable<TriviaAnswer> answers) =>
      answers.fold<int>(0, (total, answer) => total + pointsFor(answer));

  static CompletedTriviaGame complete({
    required List<TriviaAnswer> answers,
    required int durationMs,
    required DateTime playedAt,
  }) {
    return CompletedTriviaGame(
      result: TriviaResult(
        score: totalScore(answers),
        correctAnswers: answers.where((answer) => answer.correct).length,
        totalQuestions: answers.length,
        durationMs: durationMs,
        playedAt: playedAt,
      ),
      answers: answers,
    );
  }
}
