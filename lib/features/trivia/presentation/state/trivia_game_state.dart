import 'package:pokedex_flutter/features/trivia/domain/entities/achievement.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_availability.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_question.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_result.dart';

sealed class TriviaGameState {
  const TriviaGameState();
}

final class TriviaIdle extends TriviaGameState {
  const TriviaIdle();
}

final class TriviaLoading extends TriviaGameState {
  const TriviaLoading();
}

final class TriviaUnavailable extends TriviaGameState {
  const TriviaUnavailable(this.availability);
  final TriviaAvailability availability;
}

final class TriviaStartFailed extends TriviaGameState {
  const TriviaStartFailed(this.error);
  final Object error;
}

final class TriviaQuestionActive extends TriviaGameState {
  const TriviaQuestionActive({
    required this.question,
    required this.number,
    required this.remainingMs,
    required this.score,
  });
  final TriviaQuestion question;
  final int number, remainingMs, score;
}

final class TriviaAnswerRevealed extends TriviaGameState {
  const TriviaAnswerRevealed({
    required this.question,
    required this.number,
    required this.selectedId,
    required this.correct,
    required this.score,
    required this.points,
  });
  final TriviaQuestion question;
  final int number, score, points;
  final int? selectedId;
  final bool correct;
  bool get timedOut => selectedId == null;
}

final class TriviaSaving extends TriviaGameState {
  const TriviaSaving();
}

final class TriviaSaveFailed extends TriviaGameState {
  const TriviaSaveFailed(this.error, {required this.gameSaved});
  final Object error;
  final bool gameSaved;
}

final class TriviaCompleted extends TriviaGameState {
  TriviaCompleted({
    required this.game,
    required this.resultId,
    required Set<AchievementKey> unlocked,
  }) : unlocked = Set.unmodifiable(unlocked);
  final CompletedTriviaGame game;
  final int resultId;
  final Set<AchievementKey> unlocked;
}

final class TriviaQuestionPreparing extends TriviaGameState {
  const TriviaQuestionPreparing(
    this.question,
    this.number,
    this.score,
    this.ticket,
  );
  final TriviaQuestion question;
  final int number, score, ticket;
}

final class TriviaImageFailed extends TriviaGameState {
  const TriviaImageFailed(this.preparing);
  final TriviaQuestionPreparing preparing;
}
