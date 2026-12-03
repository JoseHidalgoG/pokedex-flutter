import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/achievement.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_answer.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_result.dart';
import 'package:pokedex_flutter/features/trivia/domain/services/achievement_evaluator.dart';
import 'package:pokedex_flutter/features/trivia/domain/services/trivia_scoring.dart';

CompletedTriviaGame game(String pattern, {int ms = 5000}) =>
    TriviaScoring.complete(
      answers: [
        for (var i = 0; i < pattern.length; i++)
          TriviaAnswer(
            pokemonId: i + 1,
            correct: pattern[i] == '1',
            responseMs: ms,
          ),
      ],
      durationMs: ms * pattern.length,
      playedAt: DateTime.utc(2026),
    );

void main() {
  Set<AchievementKey> evaluate(
    String pattern, {
    int ms = 5000,
    int count = 1,
    Set<AchievementKey> existing = const {},
  }) => AchievementEvaluator.evaluate(
    game: game(pattern, ms: ms),
    completedGames: count,
    alreadyUnlocked: existing,
  );
  test('first game even with no correct answers', () {
    expect(evaluate('0000000000'), {AchievementKey.firstGame});
  });
  test('five consecutive correct answers', () {
    expect(evaluate('0011111000'), contains(AchievementKey.streakOfFive));
  });
  test('incorrect answer breaks streak', () {
    expect(
      evaluate('1111011110'),
      isNot(contains(AchievementKey.streakOfFive)),
    );
  });
  test('perfect game', () {
    expect(evaluate('1111111111'), contains(AchievementKey.perfectGame));
  });
  test('nine correct is not perfect', () {
    expect(evaluate('1111111110'), isNot(contains(AchievementKey.perfectGame)));
  });
  test('lightning strictly below three seconds', () {
    expect(
      evaluate('1000000000', ms: 2999),
      contains(AchievementKey.lightningAnswer),
    );
    expect(
      evaluate('1000000000', ms: 3000),
      isNot(contains(AchievementKey.lightningAnswer)),
    );
  });
  test('fast wrong answers do not unlock lightning', () {
    expect(
      evaluate('0000000000', ms: 0),
      isNot(contains(AchievementKey.lightningAnswer)),
    );
  });
  test('ten games threshold', () {
    expect(
      evaluate('0000000000', count: 9),
      isNot(contains(AchievementKey.tenGames)),
    );
    expect(
      evaluate('0000000000', count: 10),
      contains(AchievementKey.tenGames),
    );
  });
  test('score threshold inclusive', () {
    expect(evaluate('1111111111'), contains(AchievementKey.twoThousandPoints));
    expect(
      evaluate('1111111111', ms: 5001),
      isNot(contains(AchievementKey.twoThousandPoints)),
    );
  });
  test('all six can unlock together', () {
    expect(
      evaluate('1111111111', ms: 0, count: 10),
      AchievementKey.values.toSet(),
    );
  });
  test('previously unlocked keys excluded', () {
    expect(
      evaluate(
        '1111111111',
        ms: 0,
        count: 10,
        existing: AchievementKey.values.toSet(),
      ),
      isEmpty,
    );
  });
  test('result immutable', () {
    expect(() => evaluate('0000000000').clear(), throwsUnsupportedError);
  });
  test('requires a saved game count', () {
    expect(() => evaluate('0000000000', count: 0), throwsArgumentError);
  });
}
