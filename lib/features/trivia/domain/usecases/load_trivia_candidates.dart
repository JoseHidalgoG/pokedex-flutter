import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_availability.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_candidates.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_pokemon.dart';

class LoadTriviaCandidates {
  const LoadTriviaCandidates({
    required this.readCatalog,
    required this.readSavedIds,
  });
  final Future<List<TriviaPokemon>> Function() readCatalog;
  final Future<Set<int>> Function() readSavedIds;

  Future<TriviaCandidates> call({required bool isOnline}) async {
    final catalog = <int, TriviaPokemon>{};
    for (final pokemon in await readCatalog()) {
      final uri = Uri.tryParse(pokemon.imageUrl);
      if (pokemon.id > 0 &&
          pokemon.name.trim().isNotEmpty &&
          uri != null &&
          (uri.scheme == 'https' || uri.scheme == 'http') &&
          uri.host.isNotEmpty) {
        catalog.putIfAbsent(pokemon.id, () => pokemon);
      }
    }
    final savedIds = await readSavedIds();
    final saved = catalog.values.where((p) => savedIds.contains(p.id)).toList();
    return TriviaCandidates(
      availability: TriviaAvailability(
        isOnline: isOnline,
        catalogCount: catalog.length,
        savedArtworkCount: saved.length,
      ),
      pokemon: isOnline ? catalog.values.toList() : saved,
    );
  }
}
