import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pokedex_flutter/features/trivia/presentation/controllers/trivia_game_controller.dart';
import 'package:pokedex_flutter/features/trivia/presentation/state/trivia_game_state.dart';

final triviaGameProvider =
    NotifierProvider<TriviaGameController, TriviaGameState>(
      TriviaGameController.new,
    );
