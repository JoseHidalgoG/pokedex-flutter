import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_answer.dart';
import 'package:pokedex_flutter/features/trivia/domain/services/trivia_scoring.dart';

TriviaAnswer answer(int ms, {bool correct = true, int id = 1}) =>
    TriviaAnswer(pokemonId: id, correct: correct, responseMs: ms);

void main() {
  for (final entry in {
    0: 250,
    1: 240,
    1000: 240,
    4200: 200,
    14000: 110,
    14999: 100,
  }.entries) {
    test('correct answer at ${entry.key} ms earns ${entry.value} points', () {
      expect(TriviaScoring.pointsFor(answer(entry.key)), entry.value);
    });
  }
  test('wrong answer earns zero', () {
    expect(TriviaScoring.pointsFor(answer(0, correct: false)), 0);
  });
  test('timeout earns zero', () {
    expect(TriviaScoring.pointsFor(answer(15000, correct: false)), 0);
  });
  test('maximum score is 2500', () {
    expect(
      TriviaScoring.totalScore(List.generate(10, (i) => answer(0, id: i + 1))),
      2500,
    );
  });
  test('empty score is zero', () {
    expect(TriviaScoring.totalScore([]), 0);
  });
  test('completes game using calculated values', () {
    final date = DateTime.utc(2026, 11, 29);
    final answers = List.generate(
      10,
      (i) => answer(1000, correct: i < 5, id: i + 1),
    );
    final game = TriviaScoring.complete(
      answers: answers,
      durationMs: 12000,
      playedAt: date,
    );
    expect(game.result.score, 1200);
    expect(game.result.correctAnswers, 5);
    expect(game.result.totalQuestions, 10);
    expect(game.result.durationMs, 12000);
    expect(game.result.playedAt, date);
    expect(game.answers, orderedEquals(answers));
  });
  test('rejects incomplete game', () {
    expect(
      () => TriviaScoring.complete(
        answers: [answer(0)],
        durationMs: 0,
        playedAt: DateTime.utc(2026),
      ),
      throwsArgumentError,
    );
  });
}
