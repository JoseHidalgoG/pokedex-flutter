import 'dart:math';

import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_pokemon.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_question.dart';
import 'package:pokedex_flutter/features/trivia/domain/trivia_rules.dart';

class TriviaQuestionGenerator {
  TriviaQuestionGenerator({Random? random}) : _random = random ?? Random();
  final Random _random;

  List<TriviaQuestion> generate(List<TriviaPokemon> candidates) {
    final unique = <int, TriviaPokemon>{};
    for (final pokemon in candidates) {
      unique.putIfAbsent(pokemon.id, () => pokemon);
    }
    final pool = unique.values.toList();
    if (pool.length < TriviaRules.questionsPerGame) {
      throw ArgumentError('Not enough unique Pokemon for a game.');
    }
    pool.shuffle(_random);
    return List.unmodifiable([
      for (final pokemon in pool.take(TriviaRules.questionsPerGame))
        _question(pokemon, pool),
    ]);
  }

  TriviaQuestion _question(TriviaPokemon pokemon, List<TriviaPokemon> pool) {
    final distractors = pool.where((p) => p.id != pokemon.id).toList()
      ..shuffle(_random);
    final options = [
      pokemon,
      ...distractors.take(TriviaRules.optionsPerQuestion - 1),
    ]..shuffle(_random);
    return TriviaQuestion(pokemon: pokemon, options: options);
  }
}
