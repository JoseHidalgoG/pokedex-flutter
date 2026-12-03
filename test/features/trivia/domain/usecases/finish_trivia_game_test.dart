import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/achievement.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_result.dart';
import 'package:pokedex_flutter/features/trivia/domain/repositories/trivia_repository.dart';
import 'package:pokedex_flutter/features/trivia/domain/usecases/finish_trivia_game.dart';

import '../services/achievement_evaluator_test.dart' show game;

class FakeRepository implements TriviaRepository {
  int count = 0;
  bool failUnlock = false;
  int unlockCalls = 0;
  final achievements = <AchievementKey, Achievement>{};
  @override
  Future<int> saveGame(CompletedTriviaGame game) async => ++count;
  @override
  Future<int> countCompletedGames() async => count;
  @override
  Stream<List<TriviaResult>> watchRanking({int limit = 10}) => Stream.value([]);
  @override
  Stream<List<Achievement>> watchAchievements() =>
      Stream.value(achievements.values.toList());
  @override
  Future<void> unlockAchievements(
    Set<AchievementKey> keys, {
    required DateTime unlockedAt,
  }) async {
    unlockCalls++;
    if (failUnlock) throw StateError('write failed');
    for (final key in keys) {
      achievements.putIfAbsent(
        key,
        () => Achievement(key: key, unlockedAt: unlockedAt),
      );
    }
  }
}

void main() {
  test('save then evaluate and persist', () async {
    final repo = FakeRepository();
    final finish = FinishTriviaGame(repo);
    final completed = game('0000000000');
    expect(await finish.save(completed), 1);
    expect(await finish.evaluateAndUnlock(completed), {
      AchievementKey.firstGame,
    });
    expect(
      repo.achievements[AchievementKey.firstGame]!.unlockedAt,
      completed.result.playedAt,
    );
  });
  test('repeat evaluation does not write again', () async {
    final repo = FakeRepository();
    final finish = FinishTriviaGame(repo);
    final completed = game('0000000000');
    await finish.save(completed);
    await finish.evaluateAndUnlock(completed);
    expect(await finish.evaluateAndUnlock(completed), isEmpty);
    expect(repo.unlockCalls, 1);
  });
  test('unlock failure can be retried without saving again', () async {
    final repo = FakeRepository()..failUnlock = true;
    final finish = FinishTriviaGame(repo);
    final completed = game('0000000000');
    await finish.save(completed);
    await expectLater(finish.evaluateAndUnlock(completed), throwsStateError);
    repo.failUnlock = false;
    expect(await finish.evaluateAndUnlock(completed), {
      AchievementKey.firstGame,
    });
    expect(repo.count, 1);
  });
}
