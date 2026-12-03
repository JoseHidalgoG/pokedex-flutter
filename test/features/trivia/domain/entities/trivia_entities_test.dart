import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_pokemon.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_question.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_answer.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_result.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_availability.dart';
import 'package:pokedex_flutter/features/trivia/domain/trivia_rules.dart';

void main() {
  final pokemon = List.generate(
    4,
    (i) => TriviaPokemon(
      id: i + 1,
      name: 'pokemon-$i',
      imageUrl: 'https://example.com/$i.png',
    ),
  );
  TriviaResult result({int score = 1000, int correct = 10}) => TriviaResult(
    score: score,
    correctAnswers: correct,
    totalQuestions: 10,
    durationMs: 10000,
    playedAt: DateTime(2026),
  );
  List<TriviaAnswer> answers() => List.generate(
    10,
    (i) => TriviaAnswer(pokemonId: i + 1, correct: true, responseMs: 1000),
  );

  test('reglas de la partida', () {
    expect(TriviaRules.questionsPerGame, 10);
    expect(TriviaRules.optionsPerQuestion, 4);
    expect(TriviaRules.questionTime.inSeconds, 15);
    expect(TriviaRules.maximumScore, 2500);
    expect(TriviaRules.rankingLimit, 10);
  });
  test('pregunta valida identifica la respuesta por id', () {
    final question = TriviaQuestion(pokemon: pokemon.first, options: pokemon);
    expect(question.isCorrect(1), isTrue);
    expect(question.isCorrect(2), isFalse);
  });
  test('rechaza opciones insuficientes', () {
    expect(
      () => TriviaQuestion(
        pokemon: pokemon.first,
        options: pokemon.take(3).toList(),
      ),
      throwsArgumentError,
    );
  });
  test('rechaza opciones duplicadas', () {
    expect(
      () => TriviaQuestion(
        pokemon: pokemon.first,
        options: [pokemon.first, ...pokemon.take(3)],
      ),
      throwsArgumentError,
    );
  });
  test('rechaza ausencia de respuesta correcta', () {
    expect(
      () => TriviaQuestion(
        pokemon: const TriviaPokemon(id: 99, name: 'other', imageUrl: ''),
        options: pokemon,
      ),
      throwsArgumentError,
    );
  });
  test('opciones inmutables y copia defensiva', () {
    final options = [...pokemon];
    final question = TriviaQuestion(pokemon: pokemon.first, options: options);
    options.clear();
    expect(question.options.length, 4);
    expect(() => question.options.clear(), throwsUnsupportedError);
  });
  test('tiempo agotado se admite como fallo', () {
    expect(
      TriviaAnswer(pokemonId: 1, correct: false, responseMs: 15000).correct,
      isFalse,
    );
  });
  test('tiempo agotado no se admite como acierto', () {
    expect(
      () => TriviaAnswer(pokemonId: 1, correct: true, responseMs: 15000),
      throwsArgumentError,
    );
  });
  for (final ms in [-1, 15001]) {
    test('rechaza tiempo invalido $ms', () {
      expect(
        () => TriviaAnswer(pokemonId: 1, correct: false, responseMs: ms),
        throwsArgumentError,
      );
    });
  }
  test('rechaza puntuacion fuera del rango', () {
    expect(() => result(score: 2501), throwsArgumentError);
    expect(() => result(score: -1), throwsArgumentError);
  });
  test('rechaza cantidad de aciertos invalida', () {
    expect(() => result(correct: 11), throwsArgumentError);
  });
  test('partida completa conserva respuestas inmutables', () {
    final source = answers();
    final game = CompletedTriviaGame(result: result(), answers: source);
    source.clear();
    expect(game.answers.length, 10);
    expect(() => game.answers.clear(), throwsUnsupportedError);
  });
  test('rechaza partida con respuestas insuficientes', () {
    expect(
      () => CompletedTriviaGame(result: result(), answers: []),
      throwsArgumentError,
    );
  });
  test('rechaza conteo de aciertos inconsistente', () {
    expect(
      () => CompletedTriviaGame(result: result(correct: 9), answers: answers()),
      throwsArgumentError,
    );
  });
  for (final count in [0, 19, 20, 21]) {
    test('disponibilidad offline con $count imagenes', () {
      final availability = TriviaAvailability(
        isOnline: false,
        catalogCount: 30,
        savedArtworkCount: count,
      );
      expect(availability.canStart, count >= 20);
      expect(availability.missingOfflineArtwork, count >= 20 ? 0 : 20 - count);
    });
  }
  test('online permite iniciar con diez candidatos sin cache', () {
    expect(
      TriviaAvailability(
        isOnline: true,
        catalogCount: 10,
        savedArtworkCount: 0,
      ).canStart,
      isTrue,
    );
  });
  test('online no permite iniciar con nueve candidatos', () {
    expect(
      TriviaAvailability(
        isOnline: true,
        catalogCount: 9,
        savedArtworkCount: 0,
      ).canStart,
      isFalse,
    );
  });
  test('rechaza conteos inconsistentes', () {
    expect(
      () => TriviaAvailability(
        isOnline: false,
        catalogCount: 10,
        savedArtworkCount: 11,
      ),
      throwsArgumentError,
    );
  });
}
