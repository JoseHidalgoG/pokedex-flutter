import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pokedex_flutter/core/database/app_database_provider.dart';
import 'package:pokedex_flutter/features/catalog/presentation/providers/catalog_providers.dart';
import 'package:pokedex_flutter/features/catalog/presentation/providers/pokemon_image_providers.dart';
import 'package:pokedex_flutter/features/connectivity/connectivity_providers.dart';
import 'package:pokedex_flutter/features/connectivity/domain/connectivity_status.dart';
import 'package:pokedex_flutter/features/settings/presentation/providers/image_storage_providers.dart';
import 'package:pokedex_flutter/features/trivia/data/local/trivia_dao.dart';
import 'package:pokedex_flutter/features/trivia/data/repositories/trivia_repository_impl.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/achievement.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_candidates.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_pokemon.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_result.dart';
import 'package:pokedex_flutter/features/trivia/domain/repositories/trivia_repository.dart';
import 'package:pokedex_flutter/features/trivia/domain/services/trivia_question_generator.dart';
import 'package:pokedex_flutter/features/trivia/domain/usecases/finish_trivia_game.dart';
import 'package:pokedex_flutter/features/trivia/domain/usecases/load_trivia_candidates.dart';

final triviaDaoProvider = Provider<TriviaDao>(
  (ref) => TriviaDao(ref.watch(appDatabaseProvider)),
);
final triviaRepositoryProvider = Provider<TriviaRepository>(
  (ref) => TriviaRepositoryImpl(ref.watch(triviaDaoProvider)),
);
final triviaQuestionGeneratorProvider = Provider<TriviaQuestionGenerator>(
  (ref) => TriviaQuestionGenerator(),
);
final finishTriviaGameProvider = Provider<FinishTriviaGame>(
  (ref) => FinishTriviaGame(ref.watch(triviaRepositoryProvider)),
);

final loadTriviaCandidatesProvider = Provider<LoadTriviaCandidates>((ref) {
  final watchCatalog = ref.watch(watchCatalogProvider);
  final saved = ref.watch(getPokemonIdsWithSavedArtworkProvider);
  return LoadTriviaCandidates(
    readCatalog: () async => [
      for (final p in await watchCatalog().first)
        TriviaPokemon(id: p.id, name: p.name, imageUrl: p.imageUrl),
    ],
    readSavedIds: saved.call,
  );
});

final triviaCandidatesProvider = FutureProvider.autoDispose<TriviaCandidates>((
  ref,
) async {
  final loader = ref.watch(loadTriviaCandidatesProvider);
  ref.watch(catalogCountProvider);
  ref.watch(savedImagesSizeProvider);
  final connectivity = await ref.watch(connectivityStatusProvider.future);
  return loader(isOnline: connectivity == ConnectivityStatus.online);
});

final triviaRankingProvider = StreamProvider.autoDispose<List<TriviaResult>>(
  (ref) => ref.watch(triviaRepositoryProvider).watchRanking(),
);
final triviaAchievementsProvider =
    StreamProvider.autoDispose<List<Achievement>>(
      (ref) => ref.watch(triviaRepositoryProvider).watchAchievements(),
    );
