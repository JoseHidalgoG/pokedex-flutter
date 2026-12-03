import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_pokemon.dart';
import 'package:pokedex_flutter/features/trivia/domain/usecases/load_trivia_candidates.dart';

TriviaPokemon pokemon(int id, {String? url, String? name}) => TriviaPokemon(
  id: id,
  name: name ?? 'pokemon-$id',
  imageUrl: url ?? 'https://example.com/$id.png',
);
List<TriviaPokemon> catalog(int n) => List.generate(n, (i) => pokemon(i + 1));
LoadTriviaCandidates loader(List<TriviaPokemon> rows, Set<int> ids) =>
    LoadTriviaCandidates(
      readCatalog: () async => rows,
      readSavedIds: () async => ids,
    );

void main() {
  for (final n in [0, 9, 10]) {
    test('online with $n candidates', () async {
      final result = await loader(catalog(n), {})(isOnline: true);
      expect(result.availability.canStart, n >= 10);
      expect(result.pokemon.length, n);
    });
  }
  for (final n in [0, 19, 20, 50]) {
    test('offline with $n saved images', () async {
      final result = await loader(catalog(60), {
        for (var i = 1; i <= n; i++) i,
      })(isOnline: false);
      expect(result.availability.canStart, n >= 20);
      expect(result.pokemon.length, n);
      expect(result.availability.missingOfflineArtwork, n >= 20 ? 0 : 20 - n);
    });
  }
  test('duplicates and unknown saved IDs do not count', () async {
    final result = await loader([pokemon(1), pokemon(1), pokemon(2)], {1, 99})(
      isOnline: false,
    );
    expect(result.availability.catalogCount, 2);
    expect(result.availability.savedArtworkCount, 1);
    expect(result.pokemon.single.id, 1);
  });
  test('invalid names and URLs are excluded', () async {
    final result = await loader(
      [
        pokemon(1),
        pokemon(2, url: ''),
        pokemon(3, url: 'invalid'),
        pokemon(4, name: ' '),
      ],
      {1, 2, 3, 4},
    )(isOnline: true);
    expect(result.pokemon.single.id, 1);
  });
  test('candidate list is immutable', () async {
    final result = await loader(catalog(10), {})(isOnline: true);
    expect(() => result.pokemon.clear(), throwsUnsupportedError);
  });
  test('each call checks current saved IDs', () async {
    final ids = {for (var i = 1; i <= 20; i++) i};
    final load = loader(catalog(20), ids);
    expect((await load(isOnline: false)).availability.canStart, isTrue);
    ids.clear();
    expect((await load(isOnline: false)).availability.canStart, isFalse);
  });
  test('cache errors propagate for UI retry', () async {
    final load = LoadTriviaCandidates(
      readCatalog: () async => catalog(20),
      readSavedIds: () async => throw StateError('cache'),
    );
    await expectLater(load(isOnline: false), throwsStateError);
  });
}
