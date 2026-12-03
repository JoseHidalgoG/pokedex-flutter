import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_pokemon.dart';
import 'package:pokedex_flutter/features/trivia/domain/services/trivia_question_generator.dart';

List<TriviaPokemon> candidates(int count) => List.generate(
  count,
  (i) => TriviaPokemon(
    id: i + 1,
    name: 'pokemon${i + 1}',
    imageUrl: 'https://example.com/${i + 1}.png',
  ),
);

void main() {
  test('generates ten unique protagonists and four distinct options', () {
    final questions = TriviaQuestionGenerator(random: Random(42))
        .generate(candidates(20));
    expect(questions, hasLength(10));
    expect(questions.map((q) => q.pokemon.id).toSet(), hasLength(10));
    for (final q in questions) {
      expect(q.options, hasLength(4));
      expect(q.options.map((p) => p.id).toSet(), hasLength(4));
      expect(q.options.where((p) => q.isCorrect(p.id)), hasLength(1));
      expect(q.options.every((p) => p.id >= 1 && p.id <= 20), isTrue);
    }
  });
  test('accepts exactly ten candidates', () {
    expect(TriviaQuestionGenerator().generate(candidates(10)), hasLength(10));
  });
  test('rejects fewer than ten unique candidates', () {
    final pool = candidates(9);
    expect(
      () => TriviaQuestionGenerator().generate([...pool, ...pool]),
      throwsArgumentError,
    );
  });
  test('rejects empty pool', () {
    expect(() => TriviaQuestionGenerator().generate([]), throwsArgumentError);
  });
  test('deduplicates candidates by id', () {
    final pool = candidates(10);
    final questions = TriviaQuestionGenerator().generate([...pool, ...pool]);
    expect(questions.map((q) => q.pokemon.id).toSet(), hasLength(10));
  });
  test('does not mutate input', () {
    final pool = List<TriviaPokemon>.unmodifiable(candidates(20));
    TriviaQuestionGenerator().generate(pool);
    expect(
      pool.map((p) => p.id),
      orderedEquals(List.generate(20, (i) => i + 1)),
    );
  });
  test('same seed reproduces questions and option order', () {
    final pool = candidates(20);
    final a = TriviaQuestionGenerator(random: Random(42)).generate(pool);
    final b = TriviaQuestionGenerator(random: Random(42)).generate(pool);
    for (var i = 0; i < a.length; i++) {
      expect(a[i].pokemon.id, b[i].pokemon.id);
      expect(
        a[i].options.map((p) => p.id),
        orderedEquals(b[i].options.map((p) => p.id)),
      );
    }
  });
  test('correct answer can appear in every position', () {
    final generator = TriviaQuestionGenerator(random: Random(42));
    final positions = <int>{};
    for (var i = 0; i < 20; i++) {
      for (final q in generator.generate(candidates(20))) {
        positions.add(q.options.indexWhere((p) => q.isCorrect(p.id)));
      }
    }
    expect(positions, {0, 1, 2, 3});
  });
  test('generated list is immutable', () {
    final questions = TriviaQuestionGenerator().generate(candidates(10));
    expect(() => questions.clear(), throwsUnsupportedError);
  });
}
