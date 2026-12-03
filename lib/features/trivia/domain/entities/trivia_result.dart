import 'package:pokedex_flutter/features/trivia/domain/trivia_rules.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_answer.dart';

class TriviaResult {
  TriviaResult({
    this.id,
    required this.score,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.durationMs,
    required this.playedAt,
  }) {
    if (totalQuestions != TriviaRules.questionsPerGame ||
        correctAnswers < 0 ||
        correctAnswers > totalQuestions ||
        score < 0 ||
        score > TriviaRules.maximumScore ||
        durationMs < 0) {
      throw ArgumentError('Invalid completed trivia result.');
    }
  }

  final int? id;
  final int score;
  final int correctAnswers;
  final int totalQuestions;
  final int durationMs;
  final DateTime playedAt;
}

class CompletedTriviaGame {
  CompletedTriviaGame({
    required this.result,
    required List<TriviaAnswer> answers,
  }) : answers = List.unmodifiable(answers) {
    if (this.answers.length != result.totalQuestions ||
        this.answers.where((answer) => answer.correct).length !=
            result.correctAnswers) {
      throw ArgumentError('Answers do not match the result.');
    }
  }

  final TriviaResult result;
  final List<TriviaAnswer> answers;
}
