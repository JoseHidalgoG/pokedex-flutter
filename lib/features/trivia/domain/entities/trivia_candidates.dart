import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_availability.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_pokemon.dart';

class TriviaCandidates {
  TriviaCandidates({
    required this.availability,
    required List<TriviaPokemon> pokemon,
  }) : pokemon = List.unmodifiable(pokemon);
  final TriviaAvailability availability;
  final List<TriviaPokemon> pokemon;
}
