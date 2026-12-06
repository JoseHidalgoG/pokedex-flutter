import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_question.dart';
import 'package:pokedex_flutter/features/trivia/domain/trivia_rules.dart';
import 'package:pokedex_flutter/features/trivia/presentation/providers/trivia_game_providers.dart';
import 'package:pokedex_flutter/features/trivia/presentation/state/trivia_game_state.dart';
import 'package:pokedex_flutter/features/trivia/presentation/widgets/trivia_pokemon_artwork.dart';
import 'package:pokedex_flutter/features/trivia/presentation/widgets/trivia_countdown.dart';
import 'package:pokedex_flutter/features/trivia/presentation/widgets/trivia_answer_options.dart';
import 'package:pokedex_flutter/features/trivia/presentation/screens/trivia_result_screen.dart';

class TriviaGameScreen extends ConsumerStatefulWidget {
  const TriviaGameScreen({super.key, this.artworkBuilder});
  final Widget Function(
    String url,
    bool revealed,
    VoidCallback onReady,
    VoidCallback onFailed,
  )?
  artworkBuilder;
  @override
  ConsumerState<TriviaGameScreen> createState() => _TriviaGameScreenState();
}

class _TriviaGameScreenState extends ConsumerState<TriviaGameScreen> {
  int _ticket = 0;
  bool _exiting = false;
  bool _confirming = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = ref.read(triviaGameProvider.notifier);
      controller.abandon();
      controller.start();
    });
  }

  Future<void> _exit() async {
    if (_confirming || _exiting) return;
    final state = ref.read(triviaGameProvider);
    if (state is TriviaSaving) return;
    final l = AppLocalizations.of(context)!;
    _confirming = true;
    final confirmed =
        state is TriviaCompleted ||
        state is TriviaUnavailable ||
        state is TriviaStartFailed ||
        await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(l.triviaExit),
                content: Text(l.triviaExitMessage),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(l.triviaContinue),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(l.triviaExit),
                  ),
                ],
              ),
            ) ==
            true;
    _confirming = false;
    if (!mounted ||
        !confirmed ||
        ref.read(triviaGameProvider) is TriviaSaving) {
      return;
    }
    ref.read(triviaGameProvider.notifier).abandon();
    setState(() => _exiting = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final state = ref.watch(triviaGameProvider);
    final controller = ref.read(triviaGameProvider.notifier);
    Widget message(String text, {VoidCallback? retry}) => Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            if (retry != null)
              OutlinedButton(onPressed: retry, child: Text(l.retry)),
          ],
        ),
      ),
    );
    Widget question(
      TriviaQuestion q,
      int number,
      int score, {
      int? remaining,
      TriviaAnswerRevealed? answer,
      required int ticket,
    }) => ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          runSpacing: 4,
          children: [
            Text('$number/${TriviaRules.questionsPerGame}'),
            Text('${l.triviaScore}: $score'),
          ],
        ),
        TriviaCountdown(
          remainingMs:
              remaining ??
              (answer == null ? TriviaRules.questionTime.inMilliseconds : 0),
        ),
        KeyedSubtree(
          key: ValueKey(ticket),
          child:
              widget.artworkBuilder?.call(
                q.pokemon.imageUrl,
                answer != null,
                () => controller.imageReady(ticket),
                () => controller.imageFailed(ticket),
              ) ??
              TriviaPokemonArtwork(
                url: q.pokemon.imageUrl,
                revealed: answer != null,
                onReady: () => controller.imageReady(ticket),
                onFailed: () => controller.imageFailed(ticket),
              ),
        ),
        const SizedBox(height: 12),
        TriviaAnswerOptions(
          question: q,
          onAnswer: remaining == null ? null : controller.answer,
          revealed: answer != null,
          selectedId: answer?.selectedId,
        ),
        if (answer != null) ...[
          TweenAnimationBuilder<double>(
            key: ValueKey('feedback-$ticket'),
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            builder: (context, opacity, child) => Opacity(
              opacity: opacity,
              alwaysIncludeSemantics: true,
              child: child,
            ),
            child: Semantics(
              liveRegion: true,
              child: Column(
                children: [
                  Text(
                    answer.timedOut
                        ? l.triviaTimeout
                        : answer.correct
                        ? l.triviaCorrect
                        : l.triviaWrong,
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    '${q.pokemon.name} · +${answer.points}',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          FilledButton(
            onPressed: controller.next,
            child: Text(
              number == TriviaRules.questionsPerGame
                  ? l.triviaFinish
                  : l.triviaNext,
            ),
          ),
        ],
      ],
    );
    if (state is TriviaQuestionPreparing) _ticket = state.ticket;
    final body = switch (state) {
      TriviaQuestionPreparing() => question(
        state.question,
        state.number,
        state.score,
        ticket: _ticket,
      ),
      TriviaQuestionActive() => question(
        state.question,
        state.number,
        state.score,
        remaining: state.remainingMs,
        ticket: _ticket,
      ),
      TriviaAnswerRevealed() => question(
        state.question,
        state.number,
        state.score,
        answer: state,
        ticket: _ticket,
      ),
      TriviaImageFailed() => message(
        l.triviaImageError,
        retry: controller.retryImage,
      ),
      TriviaUnavailable() => message(
        state.availability.isOnline
            ? l.triviaMissingCatalog
            : l.triviaMissingImages(state.availability.missingOfflineArtwork),
        retry: controller.start,
      ),
      TriviaStartFailed() => message(
        l.triviaStartError,
        retry: controller.start,
      ),
      TriviaSaveFailed() => message(
        l.triviaSaveError,
        retry: controller.retrySave,
      ),
      TriviaCompleted() => TriviaResultScreen(
        result: state,
        onReplay: controller.start,
        onBack: _exit,
      ),
      TriviaSaving() => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Center(child: CircularProgressIndicator()),
          Text(l.triviaSaving),
        ],
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
    return PopScope(
      canPop: _exiting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _exit();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.navigationTrivia),
          leading: IconButton(
            tooltip: l.triviaExit,
            onPressed: state is TriviaSaving ? null : _exit,
            icon: const Icon(Icons.close),
          ),
        ),
        body: body,
      ),
    );
  }
}
