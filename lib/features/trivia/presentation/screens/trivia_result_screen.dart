import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/achievement.dart';
import 'package:pokedex_flutter/features/trivia/domain/trivia_rules.dart';
import 'package:pokedex_flutter/features/trivia/presentation/state/trivia_game_state.dart';
import 'package:pokedex_flutter/features/trivia/presentation/widgets/trivia_achievement_label.dart';

class TriviaResultScreen extends StatelessWidget {
  const TriviaResultScreen({
    super.key,
    required this.result,
    required this.onReplay,
    required this.onBack,
  });
  final TriviaCompleted result;
  final VoidCallback onReplay, onBack;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final data = result.game.result;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final accuracy = NumberFormat.percentPattern(locale)
        .format(data.correctAnswers / data.totalQuestions);
    final seconds = NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: 1,
    ).format(data.durationMs / 1000);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.8, end: 1),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Icon(
            Icons.emoji_events,
            size: 72,
            color: theme.colorScheme.primary,
          ),
        ),
        Text(
          l.triviaFinished,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(l.triviaScore),
                Text(
                  '${data.score} / ${TriviaRules.maximumScore}',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: data.score / TriviaRules.maximumScore,
                ),
                ListTile(
                  title: Text(l.triviaCorrectCount),
                  trailing: Text(
                    '${data.correctAnswers}/${data.totalQuestions}',
                  ),
                ),
                ListTile(
                  title: Text(l.triviaAccuracy),
                  trailing: Text(accuracy),
                ),
                ListTile(
                  title: Text(l.triviaResponseTime),
                  trailing: Text('$seconds s'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(l.triviaNewAchievements, style: theme.textTheme.titleLarge),
        if (result.unlocked.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(l.triviaNoNewAchievements),
          ),
        for (final key in AchievementKey.values.where(result.unlocked.contains))
          ListTile(
            leading: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 250),
              builder: (context, opacity, child) =>
                  Opacity(opacity: opacity, child: child),
              child: const Icon(Icons.military_tech),
            ),
            title: Text(triviaAchievementLabel(l, key)),
          ),
        const SizedBox(height: 16),
        FilledButton(onPressed: onReplay, child: Text(l.triviaReplay)),
        OutlinedButton(onPressed: onBack, child: Text(l.triviaBack)),
      ],
    );
  }
}
