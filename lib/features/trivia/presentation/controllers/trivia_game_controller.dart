import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_answer.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_candidates.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_question.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_result.dart';
import 'package:pokedex_flutter/features/trivia/domain/services/trivia_scoring.dart';
import 'package:pokedex_flutter/features/trivia/domain/trivia_rules.dart';
import 'package:pokedex_flutter/features/trivia/domain/usecases/finish_trivia_game.dart';
import 'package:pokedex_flutter/features/trivia/domain/services/trivia_question_generator.dart';
import 'package:pokedex_flutter/features/trivia/presentation/state/trivia_game_state.dart';
import 'package:pokedex_flutter/features/trivia/presentation/providers/trivia_providers.dart';
import 'package:pokedex_flutter/features/connectivity/connectivity_providers.dart';
import 'package:pokedex_flutter/features/connectivity/domain/connectivity_status.dart';

class TriviaGameController extends Notifier<TriviaGameState> {
  TriviaGameController({
    this.loadCandidates,
    this.generator,
    this.finish,
    this.elapsedMs,
    this.now,
  });
  final Future<TriviaCandidates> Function()? loadCandidates;
  final TriviaQuestionGenerator? generator;
  final FinishTriviaGame? finish;
  final int Function()? elapsedMs;
  final Stopwatch _clock = Stopwatch()..start();
  int _elapsed() => elapsedMs?.call() ?? _clock.elapsedMilliseconds;
  final DateTime Function()? now;
  Timer? _timer;
  int _epoch = 0, _index = 0, _started = 0, _score = 0;
  List<TriviaQuestion> _questions = [];
  final List<TriviaAnswer> _answers = [];
  CompletedTriviaGame? _game;
  int? _savedId;

  @override
  TriviaGameState build() {
    ref.onDispose(() {
      _epoch++;
      _timer?.cancel();
    });
    return const TriviaIdle();
  }

  Future<void> start() async {
    if (state is! TriviaIdle &&
        state is! TriviaUnavailable &&
        state is! TriviaStartFailed &&
        state is! TriviaCompleted) {
      return;
    }
    final epoch = ++_epoch;
    _timer?.cancel();
    _answers.clear();
    _index = 0;
    _score = 0;
    _game = null;
    _savedId = null;
    state = const TriviaLoading();
    try {
      final candidates = await (loadCandidates ?? _loadFresh)();
      if (epoch != _epoch) return;
      if (!candidates.availability.canStart) {
        state = TriviaUnavailable(candidates.availability);
        return;
      }
      final questionGenerator =
          generator ??
          ref.read<TriviaQuestionGenerator>(triviaQuestionGeneratorProvider);

      _questions = questionGenerator.generate(candidates.pokemon);
      _prepare();
    } catch (error) {
      if (epoch == _epoch) state = TriviaStartFailed(error);
    }
  }

  Future<TriviaCandidates> _loadFresh() async {
    final loader = ref.read(loadTriviaCandidatesProvider);
    final status = await ref.read(connectivityStatusProvider.future);
    return loader(isOnline: status == ConnectivityStatus.online);
  }

  int _ticket = 0;

  void _prepare() {
    _timer?.cancel();
    state = TriviaQuestionPreparing(
      _questions[_index],
      _index + 1,
      _score,
      ++_ticket,
    );
  }

  void imageReady(int ticket) {
    final current = state;
    if (current is TriviaQuestionPreparing && current.ticket == ticket) {
      _activate();
    }
  }

  void imageFailed(int ticket) {
    final current = state;
    if (current is TriviaQuestionPreparing && current.ticket == ticket) {
      state = TriviaImageFailed(current);
    }
  }

  void retryImage() {
    if (state is TriviaImageFailed) _prepare();
  }

  void _activate() {
    _timer?.cancel();
    _started = _elapsed();
    _publish(TriviaRules.questionTime.inMilliseconds);
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      final remaining =
          TriviaRules.questionTime.inMilliseconds - (_elapsed() - _started);
      if (remaining <= 0) {
        _record(null);
      } else {
        _publish(remaining);
      }
    });
  }

  void _publish(int remaining) {
    state = TriviaQuestionActive(
      question: _questions[_index],
      number: _index + 1,
      remainingMs: remaining,
      score: _score,
    );
  }

  void answer(int pokemonId) {
    if (state is! TriviaQuestionActive) return;
    if (!_questions[_index].options.any((p) => p.id == pokemonId)) return;
    _record(pokemonId);
  }

  void _record(int? selected) {
    if (state is! TriviaQuestionActive) return;
    final limit = TriviaRules.questionTime.inMilliseconds;
    final ms = (_elapsed() - _started).clamp(0, limit).toInt();
    if (ms >= limit) selected = null;
    _timer?.cancel();
    final question = _questions[_index];
    final correct = selected != null && question.isCorrect(selected);
    final answer = TriviaAnswer(
      pokemonId: question.pokemon.id,
      correct: correct,
      responseMs: selected == null ? limit : ms,
    );
    _answers.add(answer);
    final points = TriviaScoring.pointsFor(answer);
    _score += points;
    state = TriviaAnswerRevealed(
      question: question,
      number: _index + 1,
      selectedId: selected,
      correct: correct,
      score: _score,
      points: points,
    );
  }

  Future<void> next() async {
    if (state is! TriviaAnswerRevealed) return;
    if (_index + 1 < _questions.length) {
      _index++;
      _prepare();
      return;
    }
    _game = TriviaScoring.complete(
      answers: _answers,
      durationMs: _answers.fold<int>(0, (sum, a) => sum + a.responseMs),
      playedAt: (now ?? DateTime.now)(),
    );
    await _persist();
  }

  Future<void> retrySave() async {
    if (state is TriviaSaveFailed) await _persist();
  }

  Future<void> _persist() async {
    final epoch = _epoch;
    final game = _game!;

    state = const TriviaSaving();

    try {
      final finishGame =
          finish ?? ref.read<FinishTriviaGame>(finishTriviaGameProvider);

      _savedId ??= await finishGame.save(game);

      if (epoch != _epoch) return;

      final unlocked = await finishGame.evaluateAndUnlock(game);

      if (epoch != _epoch) return;

      state = TriviaCompleted(
        game: game,
        resultId: _savedId!,
        unlocked: unlocked,
      );
    } catch (error) {
      if (epoch == _epoch) {
        state = TriviaSaveFailed(error, gameSaved: _savedId != null);
      }
    }
  }

  void abandon() {
    if (state is TriviaSaving) return;
    _epoch++;
    _timer?.cancel();
    state = const TriviaIdle();
  }
}
