import 'package:flutter/material.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';
import 'package:pokedex_flutter/features/trivia/presentation/screens/trivia_game_screen.dart';
import 'package:pokedex_flutter/features/trivia/presentation/screens/trivia_result_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_availability.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_candidates.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_pokemon.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_result.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/achievement.dart';
import 'package:pokedex_flutter/features/trivia/domain/repositories/trivia_repository.dart';
import 'package:pokedex_flutter/features/trivia/domain/usecases/finish_trivia_game.dart';
import 'package:pokedex_flutter/features/trivia/presentation/controllers/trivia_game_controller.dart';
import 'package:pokedex_flutter/features/trivia/presentation/providers/trivia_game_providers.dart';
import 'package:pokedex_flutter/features/trivia/presentation/state/trivia_game_state.dart';

class _Repo implements TriviaRepository {
  int saves = 0;
  bool failSave = false, failUnlock = false;
  final keys = <AchievementKey>{};
  @override
  Future<int> saveGame(CompletedTriviaGame game) async {
    if (failSave) throw StateError('save');
    return ++saves;
  }

  @override
  Future<int> countCompletedGames() async => saves;
  @override
  Stream<List<TriviaResult>> watchRanking({int limit = 10}) => Stream.value([]);
  @override
  Stream<List<Achievement>> watchAchievements() => Stream.value([
    for (final key in keys) Achievement(key: key, unlockedAt: DateTime(2026)),
  ]);
  @override
  Future<void> unlockAchievements(
    Set<AchievementKey> keys, {
    required DateTime unlockedAt,
  }) async {
    if (failUnlock) throw StateError('unlock');
    this.keys.addAll(keys);
  }
}

void main() {
  for (final locale in [const Locale('en'), const Locale('es')]) {
    testWidgets('complete game, results and replay ${locale.languageCode}', (
      tester,
    ) async {
      final repo = _Repo();
      final container = ProviderContainer(
        overrides: [
          triviaGameProvider.overrideWith(
            () => TriviaGameController(
              loadCandidates: () async => TriviaCandidates(
                availability: TriviaAvailability(
                  isOnline: false,
                  catalogCount: 20,
                  savedArtworkCount: 20,
                ),
                pokemon: [
                  for (var i = 1; i <= 20; i++)
                    TriviaPokemon(
                      id: i,
                      name: 'pokemon-$i',
                      imageUrl: 'https://example.com/$i.png',
                    ),
                ],
              ),
              finish: FinishTriviaGame(repo),
              elapsedMs: () => 2000,
            ),
          ),
        ],
      );
      try {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: TriviaGameScreen(
                artworkBuilder: (url, revealed, ready, failed) => TextButton(
                  onPressed: ready,
                  child: Text(revealed ? 'revealed-artwork' : 'test-artwork'),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        final l = AppLocalizations.of(
          tester.element(find.byType(TriviaGameScreen)),
        )!;
        for (var i = 0; i < 10; i++) {
          final preparing =
              container.read(triviaGameProvider) as TriviaQuestionPreparing;
          await tester.tap(find.text('test-artwork'));
          await tester.pump();
          expect(
            container.read(triviaGameProvider),
            isA<TriviaQuestionActive>(),
          );
          final option = find.text(preparing.question.pokemon.name);
          await tester.ensureVisible(option);
          await tester.tap(option);
          await tester.pump();
          expect(
            container.read(triviaGameProvider),
            isA<TriviaAnswerRevealed>(),
          );
          expect(find.text('revealed-artwork'), findsOneWidget);
          final next = find.text(i == 9 ? l.triviaFinish : l.triviaNext);
          await tester.ensureVisible(next);
          await tester.tap(next);
          await tester.pump();
          await tester.pump();
        }
        expect(find.byType(TriviaResultScreen), findsOneWidget);
        expect(find.text('2500 / 2500'), findsOneWidget);
        expect(find.text('10/10'), findsOneWidget);
        expect(repo.saves, 1);
        final replay = find.text(l.triviaReplay);
        await tester.scrollUntilVisible(replay, 200);
        await tester.tap(replay);
        await tester.pump();
        await tester.pump();
        expect(
          container.read(triviaGameProvider),
          isA<TriviaQuestionPreparing>(),
        );
        expect(repo.saves, 1);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
      }
    });
  }
}
