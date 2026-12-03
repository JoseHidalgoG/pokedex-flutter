import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/core/database/app_database.dart';
import 'package:pokedex_flutter/core/database/app_database_provider.dart';
import 'package:pokedex_flutter/features/catalog/presentation/providers/catalog_providers.dart';
import 'package:pokedex_flutter/features/connectivity/connectivity_providers.dart';
import 'package:pokedex_flutter/features/connectivity/domain/connectivity_status.dart';
import 'package:pokedex_flutter/features/settings/presentation/providers/image_storage_providers.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_pokemon.dart';
import 'package:pokedex_flutter/features/trivia/domain/usecases/load_trivia_candidates.dart';
import 'package:pokedex_flutter/features/trivia/presentation/providers/trivia_providers.dart';

void main() {
  late ProviderContainer container;
  late StreamController<ConnectivityStatus> connectivity;
  late StreamController<int> counts;
  late int count;
  late int saved;
  late bool fail;

  setUp(() {
    count = 30;
    saved = 19;
    fail = false;
    connectivity = StreamController<ConnectivityStatus>();
    counts = StreamController<int>();
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        connectivityStatusProvider.overrideWith((ref) => connectivity.stream),
        catalogCountProvider.overrideWith((ref) => counts.stream),
        savedImagesSizeProvider.overrideWith((ref) async => saved * 100),
        loadTriviaCandidatesProvider.overrideWith(
          (ref) => LoadTriviaCandidates(
            readCatalog: () async => List.generate(
              count,
              (i) => TriviaPokemon(
                id: i + 1,
                name: 'pokemon-${i + 1}',
                imageUrl: 'https://example.com/${i + 1}.png',
              ),
            ),
            readSavedIds: () async {
              if (fail) throw StateError('cache');
              return {for (var i = 1; i <= saved; i++) i};
            },
          ),
        ),
      ],
    );
    container.listen(triviaCandidatesProvider, (_, _) {});
    connectivity.add(ConnectivityStatus.online);
    counts.add(count);
  });
  tearDown(() async {
    container.dispose();
    await connectivity.close();
    await counts.close();
  });

  test('connectivity changes recompute eligibility', () async {
    expect(
      (await container.read(triviaCandidatesProvider.future)).pokemon.length,
      30,
    );
    connectivity.add(ConnectivityStatus.offline);
    await Future<void>.delayed(Duration.zero);
    await container.pump();
    expect(
      (await container.read(triviaCandidatesProvider.future))
          .availability
          .canStart,
      isFalse,
    );
    connectivity.add(ConnectivityStatus.online);
    await Future<void>.delayed(Duration.zero);
    await container.pump();
    expect(
      (await container.read(triviaCandidatesProvider.future))
          .availability
          .canStart,
      isTrue,
    );
  });
  test('service unavailable uses offline candidates', () async {
    await container.read(triviaCandidatesProvider.future);
    connectivity.add(ConnectivityStatus.serviceUnavailable);
    await Future<void>.delayed(Duration.zero);
    await container.pump();
    final result = await container.read(triviaCandidatesProvider.future);
    expect(result.availability.isOnline, isFalse);
    expect(result.pokemon.length, 19);
  });
  test('catalog count changes reload candidates', () async {
    await container.read(triviaCandidatesProvider.future);
    count = 40;
    counts.add(count);
    await Future<void>.delayed(Duration.zero);
    await container.pump();
    expect(
      (await container.read(triviaCandidatesProvider.future)).pokemon.length,
      40,
    );
  });
  test('image storage invalidation reloads candidates', () async {
    await container.read(triviaCandidatesProvider.future);
    connectivity.add(ConnectivityStatus.offline);
    await Future<void>.delayed(Duration.zero);
    await container.pump();
    expect(
      (await container.read(triviaCandidatesProvider.future))
          .availability
          .canStart,
      isFalse,
    );
    saved = 20;
    container.invalidate(savedImagesSizeProvider);
    await container.pump();
    expect(
      (await container.read(triviaCandidatesProvider.future))
          .availability
          .canStart,
      isTrue,
    );
    saved = 0;
    container.invalidate(savedImagesSizeProvider);
    await container.pump();
    expect(
      (await container.read(triviaCandidatesProvider.future)).pokemon,
      isEmpty,
    );
  });
  test('cache failure can be retried', () async {
    await container.read(triviaCandidatesProvider.future);
    fail = true;
    container.invalidate(triviaCandidatesProvider);
    await expectLater(
      container.read(triviaCandidatesProvider.future),
      throwsA(anything),
    );
    fail = false;
    container.invalidate(triviaCandidatesProvider);
    expect(
      (await container.read(triviaCandidatesProvider.future))
          .availability
          .canStart,
      isTrue,
    );
  });
  test('repository and streams use shared database', () async {
    final db = AppDatabase(NativeDatabase.memory());

    final local = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );

    final rankingSubscription = local.listen(triviaRankingProvider, (_, _) {});

    final achievementsSubscription = local.listen(
      triviaAchievementsProvider,
      (_, _) {},
    );

    try {
      final repo = local.read(triviaRepositoryProvider);

      expect(await repo.countCompletedGames(), 0);

      expect(await local.read(triviaRankingProvider.future), isEmpty);

      expect(await local.read(triviaAchievementsProvider.future), isEmpty);
    } finally {
      rankingSubscription.close();
      achievementsSubscription.close();

      local.dispose();
      await db.close();
    }
  });
}
