import 'package:flutter/material.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_question.dart';

class TriviaAnswerOptions extends StatelessWidget {
  const TriviaAnswerOptions({
    super.key,
    required this.question,
    required this.onAnswer,
    this.revealed = false,
    this.selectedId,
  });
  final TriviaQuestion question;
  final ValueChanged<int>? onAnswer;
  final bool revealed;
  final int? selectedId;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final option in question.options)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OutlinedButton.icon(
            onPressed: onAnswer == null ? null : () => onAnswer!(option.id),
            icon: TweenAnimationBuilder<double>(
              key: ValueKey((question.pokemon.id, option.id, revealed)),
              tween: Tween<double>(
                begin:
                    revealed &&
                        (option.id == question.pokemon.id ||
                            option.id == selectedId)
                    ? 0.75
                    : 1.0,
                end: 1.0,
              ),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Icon(
                revealed && option.id == question.pokemon.id
                    ? Icons.check_circle
                    : revealed && option.id == selectedId
                    ? Icons.cancel
                    : Icons.circle_outlined,
              ),
            ),
            label: Text(option.name),
          ),
        ),
    ],
  );
}
