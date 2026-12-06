import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_pokemon.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_question.dart';
import 'package:pokedex_flutter/features/trivia/presentation/widgets/trivia_answer_options.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets('answer icons animate, reduced=$reduced', (tester) async {
      final options = [
        for (var i = 1; i <= 4; i++)
          TriviaPokemon(
            id: i,
            name: 'pokemon-$i',
            imageUrl: 'https://example.com/$i.png',
          ),
      ];
      final question = TriviaQuestion(pokemon: options.first, options: options);
      Future<void> show(bool revealed) => tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!,
          ),
          home: Scaffold(
            body: TriviaAnswerOptions(
              question: question,
              onAnswer: revealed ? null : (_) {},
              revealed: revealed,
              selectedId: revealed ? 2 : null,
            ),
          ),
        ),
      );
      double scale(IconData icon) => tester
          .widget<Transform>(
            find
                .ancestor(
                  of: find.byIcon(icon),
                  matching: find.byType(Transform),
                )
                .first,
          )
          .transform
          .entry(0, 0);
      await show(false);
      expect(find.byIcon(Icons.circle_outlined), findsNWidgets(4));
      await show(true);
      for (final icon in [Icons.check_circle, Icons.cancel]) {
        expect(scale(icon), closeTo(reduced ? 1 : 0.75, 0.001));
      }
      await tester.pump(const Duration(milliseconds: 100));
      for (final icon in [Icons.check_circle, Icons.cancel]) {
        expect(
          scale(icon),
          reduced ? 1.0 : allOf(greaterThan(0.75), lessThan(1)),
        );
      }
      await tester.pump(const Duration(milliseconds: 100));
      for (final icon in [Icons.check_circle, Icons.cancel]) {
        expect(scale(icon), closeTo(1, 0.001));
      }
      expect(find.byIcon(Icons.circle_outlined), findsNWidgets(2));
    });
  }
}
