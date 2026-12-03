import 'package:flutter/material.dart';
import 'package:pokedex_flutter/features/trivia/domain/trivia_rules.dart';

class TriviaCountdown extends StatelessWidget {
  const TriviaCountdown({super.key, required this.remainingMs});
  final int remainingMs;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('${(remainingMs / 1000).ceil()} s'),
      LinearProgressIndicator(
        value: remainingMs / TriviaRules.questionTime.inMilliseconds,
      ),
    ],
  );
}
