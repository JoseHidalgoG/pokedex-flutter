import 'package:pokedex_flutter/features/trivia/domain/trivia_rules.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_pokemon.dart';

class TriviaQuestion {
  TriviaQuestion({required this.pokemon, required List<TriviaPokemon> options})
    : options = List.unmodifiable(options) {
    final ids = this.options.map((option) => option.id).toSet();
    if (this.options.length != TriviaRules.optionsPerQuestion ||
        ids.length != TriviaRules.optionsPerQuestion ||
        !ids.contains(pokemon.id)) {
      throw ArgumentError(
        'A question requires four distinct options including the answer.',
      );
    }
  }

  final TriviaPokemon pokemon;
  final List<TriviaPokemon> options;

  bool isCorrect(int pokemonId) => pokemon.id == pokemonId;
}
