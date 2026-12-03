import 'package:async/async.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/core/database/app_database.dart';
import 'package:pokedex_flutter/features/trivia/data/local/trivia_dao.dart';
import 'package:pokedex_flutter/features/trivia/data/repositories/trivia_repository_impl.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/achievement.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_answer.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_result.dart';
import 'package:pokedex_flutter/features/trivia/domain/services/trivia_scoring.dart';

void main() {
  late AppDatabase db;
  late TriviaRepositoryImpl repository;
  final date = DateTime.utc(2026, 11, 29);
  CompletedTriviaGame game({int correct = 10, int duration = 10000}) =>
      TriviaScoring.complete(
        answers: List.generate(
          10,
          (i) => TriviaAnswer(
            pokemonId: i + 1,
            correct: i < correct,
            responseMs: 1000,
          ),
        ),
        durationMs: duration,
        playedAt: date,
      );
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = TriviaRepositoryImpl(TriviaDao(db));
  });
  tearDown(() => db.close());

  test('empty database', () async {
    expect(await repository.countCompletedGames(), 0);
    expect(await repository.watchRanking().first, isEmpty);
    expect(await repository.watchAchievements().first, isEmpty);
  });
  test('saves result and all answers', () async {
    final id = await repository.saveGame(game(correct: 7));
    final result = (await repository.watchRanking().first).single;
    expect(result.id, id);
    expect(result.score, 1680);
    expect(result.correctAnswers, 7);
    expect(result.totalQuestions, 10);
    expect(result.durationMs, 10000);
    expect(result.playedAt.millisecondsSinceEpoch, date.millisecondsSinceEpoch);
    final answers = await db.select(db.triviaAnswersTable).get();
    expect(answers.length, 10);
    expect(answers.every((a) => a.resultId == id), isTrue);
    expect(answers.where((a) => a.correct).length, 7);
    expect(answers.map((a) => a.pokemonId).toSet(), {
      for (var i = 1; i <= 10; i++) i,
    });
    expect(answers.every((a) => a.responseMs == 1000), isTrue);
  });
  test('rolls back result when answer insertion fails', () async {
    await db.customStatement(
      'CREATE TRIGGER reject_answer BEFORE INSERT ON trivia_answers BEGIN SELECT RAISE(ABORT, \'test failure\'); END',
    );
    await expectLater(repository.saveGame(game()), throwsA(anything));
    expect(await repository.countCompletedGames(), 0);
    expect(await db.select(db.triviaAnswersTable).get(), isEmpty);
  });
  test('rejects inconsistent score', () async {
    final valid = game();
    final invalid = CompletedTriviaGame(
      result: TriviaResult(
        score: 0,
        correctAnswers: 10,
        totalQuestions: 10,
        durationMs: 10000,
        playedAt: date,
      ),
      answers: valid.answers,
    );
    await expectLater(repository.saveGame(invalid), throwsArgumentError);
    expect(await repository.countCompletedGames(), 0);
  });
  test('ranking sorts by score then duration then id', () async {
    final low = await repository.saveGame(game(correct: 1));
    final slow = await repository.saveGame(game(duration: 20000));
    final fast = await repository.saveGame(game());
    final tied = await repository.saveGame(game());
    expect((await repository.watchRanking().first).map((r) => r.id), [
      fast,
      tied,
      slow,
      low,
    ]);
  });
  test('ranking defaults to ten and supports custom limit', () async {
    for (var i = 0; i < 12; i++) {
      await repository.saveGame(game());
    }
    expect(await repository.countCompletedGames(), 12);
    expect(await repository.watchRanking().first, hasLength(10));
    expect(await repository.watchRanking(limit: 3).first, hasLength(3));
  });
  test('ranking rejects invalid limit', () {
    expect(() => repository.watchRanking(limit: 0), throwsArgumentError);
  });
  test('ranking emits after saving', () async {
    final queue = StreamQueue(repository.watchRanking());
    try {
      expect(await queue.next, isEmpty);
      await repository.saveGame(game());
      expect(await queue.next, hasLength(1));
    } finally {
      await queue.cancel();
    }
  });
  test('unlocks achievements and preserves original date', () async {
    await repository.unlockAchievements({
      AchievementKey.firstGame,
    }, unlockedAt: date);
    await repository.unlockAchievements({
      AchievementKey.firstGame,
      AchievementKey.perfectGame,
    }, unlockedAt: date.add(const Duration(days: 1)));
    final rows = await repository.watchAchievements().first;
    expect(rows.map((a) => a.key), [
      AchievementKey.firstGame,
      AchievementKey.perfectGame,
    ]);
    expect(
      rows.first.unlockedAt.millisecondsSinceEpoch,
      date.millisecondsSinceEpoch,
    );
  });
  test('empty achievement set does nothing', () async {
    await repository.unlockAchievements({}, unlockedAt: date);
    expect(await repository.watchAchievements().first, isEmpty);
  });
  test('unknown achievement keys are ignored', () async {
    await db
        .into(db.achievementsTable)
        .insert(
          AchievementsTableCompanion.insert(key: 'futureKey', unlockedAt: date),
        );
    expect(await repository.watchAchievements().first, isEmpty);
  });
}
