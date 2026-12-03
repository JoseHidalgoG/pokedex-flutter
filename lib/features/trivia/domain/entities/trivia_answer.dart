import 'package:pokedex_flutter/features/trivia/domain/trivia_rules.dart';

class TriviaAnswer {
  TriviaAnswer({
    required this.pokemonId,
    required this.correct,
    required this.responseMs,
  }) {
    if (responseMs < 0 ||
        responseMs > TriviaRules.questionTime.inMilliseconds ||
        (correct && responseMs == TriviaRules.questionTime.inMilliseconds)) {
      throw ArgumentError.value(responseMs, 'responseMs');
    }
  }

  final int pokemonId;
  final bool correct;
  final int responseMs;
}
