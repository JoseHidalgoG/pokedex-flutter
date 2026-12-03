import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fake_async/fake_async.dart';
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
  void scenario(
    String name,
    void Function(FakeAsync, ProviderContainer, TriviaGameController, _Repo)
    run, {
    int count = 20,
    bool failLoad = false,
    bool prepare = true,
  }) {
    test(name, () {
      fakeAsync((clock) {
        final repo = _Repo();
        final container = ProviderContainer(
          overrides: [
            triviaGameProvider.overrideWith(
              () => TriviaGameController(
                loadCandidates: () async {
                  if (failLoad) throw StateError('load');
                  return TriviaCandidates(
                    availability: TriviaAvailability(
                      isOnline: false,
                      catalogCount: count,
                      savedArtworkCount: count,
                    ),
                    pokemon: [
                      for (var i = 1; i <= count; i++)
                        TriviaPokemon(
                          id: i,
                          name: 'pokemon-$i',
                          imageUrl: 'https://example.com/$i.png',
                        ),
                    ],
                  );
                },
                finish: FinishTriviaGame(repo),
                elapsedMs: () => clock.elapsed.inMilliseconds,
                now: () => DateTime(2026),
              ),
            ),
          ],
        );
        try {
          final controller = container.read(triviaGameProvider.notifier);
          controller.start();
          clock.flushMicrotasks();
          if (prepare &&
              container.read(triviaGameProvider) is TriviaQuestionPreparing) {
            controller.imageReady(
              (container.read(
                triviaGameProvider,
              ) as TriviaQuestionPreparing).ticket,
            );
          }
          run(clock, container, controller, repo);
        } finally {
          container.dispose();
          clock.flushMicrotasks();
        }
      });
    });
  }

  scenario('insufficient candidates', (_, c, controller, repo) {
    expect(c.read(triviaGameProvider), isA<TriviaUnavailable>());
  }, count: 19);
  scenario('load error', (_, c, controller, repo) {
    expect(c.read(triviaGameProvider), isA<TriviaStartFailed>());
  }, failLoad: true);
  scenario('countdown and timeout', (clock, c, controller, repo) {
    expect(
      (c.read(triviaGameProvider) as TriviaQuestionActive).remainingMs,
      15000,
    );
    clock.elapse(const Duration(seconds: 14));
    expect(
      (c.read(triviaGameProvider) as TriviaQuestionActive).remainingMs,
      1000,
    );
    clock.elapse(const Duration(seconds: 1));
    final revealed = c.read(triviaGameProvider) as TriviaAnswerRevealed;
    expect(revealed.timedOut, isTrue);
    expect(revealed.score, 0);
    controller.next();
    controller.imageReady(
      (c.read(triviaGameProvider) as TriviaQuestionPreparing).ticket,
    );
    expect(
      (c.read(triviaGameProvider) as TriviaQuestionActive).remainingMs,
      15000,
    );
  });
  scenario('correct answer and duplicate ignored', (
    clock,
    c,
    controller,
    repo,
  ) {
    final q = c.read(triviaGameProvider) as TriviaQuestionActive;
    clock.elapse(const Duration(seconds: 2));
    controller.answer(-1);
    expect(c.read(triviaGameProvider), isA<TriviaQuestionActive>());
    controller.answer(q.question.pokemon.id);
    final revealed = c.read(triviaGameProvider) as TriviaAnswerRevealed;
    expect(revealed.points, 230);
    controller.answer(q.question.pokemon.id);
    clock.elapse(const Duration(seconds: 20));
    expect(c.read(triviaGameProvider), same(revealed));
  });
  scenario('wrong answer', (_, c, controller, repo) {
    final q = (c.read(triviaGameProvider) as TriviaQuestionActive).question;
    controller.answer(q.options.firstWhere((p) => p.id != q.pokemon.id).id);
    expect(
      (c.read(triviaGameProvider) as TriviaAnswerRevealed).correct,
      isFalse,
    );
  });
  scenario('abandon cancels timer', (clock, c, controller, repo) {
    controller.abandon();
    clock.elapse(const Duration(seconds: 20));
    expect(c.read(triviaGameProvider), isA<TriviaIdle>());
    expect(repo.saves, 0);
  });
  void complete(
    FakeAsync clock,
    ProviderContainer c,
    TriviaGameController controller,
  ) {
    for (var i = 0; i < 10; i++) {
      final q = c.read(triviaGameProvider) as TriviaQuestionActive;
      controller.answer(q.question.pokemon.id);
      controller.next();
      clock.flushMicrotasks();
      final state = c.read(triviaGameProvider);
      if (state is TriviaQuestionPreparing) controller.imageReady(state.ticket);
    }
  }

  scenario('complete saves and unlocks', (clock, c, controller, repo) {
    complete(clock, c, controller);
    final result = c.read(triviaGameProvider) as TriviaCompleted;
    expect(result.game.result.score, 2500);
    expect(repo.saves, 1);
    expect(result.unlocked, contains(AchievementKey.perfectGame));
  });
  scenario('retry failed save', (clock, c, controller, repo) {
    repo.failSave = true;
    complete(clock, c, controller);
    expect((c.read(triviaGameProvider) as TriviaSaveFailed).gameSaved, isFalse);
    repo.failSave = false;
    controller.retrySave();
    clock.flushMicrotasks();
    expect(c.read(triviaGameProvider), isA<TriviaCompleted>());
    expect(repo.saves, 1);
  });
  scenario('retry achievements without duplicate save', (
    clock,
    c,
    controller,
    repo,
  ) {
    repo.failUnlock = true;
    complete(clock, c, controller);
    expect((c.read(triviaGameProvider) as TriviaSaveFailed).gameSaved, isTrue);
    repo.failUnlock = false;
    controller.retrySave();
    clock.flushMicrotasks();
    expect(c.read(triviaGameProvider), isA<TriviaCompleted>());
    expect(repo.saves, 1);
  });

  scenario('image loading does not consume time or accept answers', (
    clock,
    c,
    controller,
    repo,
  ) {
    final q = c.read(triviaGameProvider) as TriviaQuestionPreparing;
    clock.elapse(const Duration(seconds: 30));
    controller.answer(q.question.pokemon.id);
    expect(c.read(triviaGameProvider), same(q));
    controller.imageReady(q.ticket);
    expect(
      (c.read(triviaGameProvider) as TriviaQuestionActive).remainingMs,
      15000,
    );
  }, prepare: false);
  scenario('image failure retry ignores stale callbacks', (
    clock,
    c,
    controller,
    repo,
  ) {
    final q = c.read(triviaGameProvider) as TriviaQuestionPreparing;
    controller.imageFailed(q.ticket);
    expect(c.read(triviaGameProvider), isA<TriviaImageFailed>());
    controller.retryImage();
    final retry = c.read(triviaGameProvider) as TriviaQuestionPreparing;
    controller.imageReady(q.ticket);
    expect(c.read(triviaGameProvider), same(retry));
    controller.imageReady(retry.ticket);
    expect(c.read(triviaGameProvider), isA<TriviaQuestionActive>());
  }, prepare: false);
  scenario('abandon during image loading ignores late callback', (
    clock,
    c,
    controller,
    repo,
  ) {
    final q = c.read(triviaGameProvider) as TriviaQuestionPreparing;
    controller.abandon();
    controller.imageReady(q.ticket);
    expect(c.read(triviaGameProvider), isA<TriviaIdle>());
  }, prepare: false);
}
