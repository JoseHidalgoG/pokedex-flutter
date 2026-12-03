import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';
import 'package:pokedex_flutter/features/trivia/presentation/providers/trivia_providers.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/achievement.dart';
import 'package:pokedex_flutter/features/trivia/presentation/widgets/trivia_achievement_label.dart';

class TriviaAchievementsScreen extends ConsumerWidget {
  const TriviaAchievementsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Scaffold(
      appBar: AppBar(title: Text(l.triviaAchievements)),
      body: ref
          .watch(triviaAchievementsProvider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l.triviaHistoryError),
                  TextButton(
                    onPressed: () => ref.invalidate(triviaAchievementsProvider),
                    child: Text(l.retry),
                  ),
                ],
              ),
            ),
            data: (items) {
              final unlocked = {for (final item in items) item.key: item};
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    l.triviaAchievementProgress(
                      unlocked.length,
                      AchievementKey.values.length,
                    ),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: unlocked.length / AchievementKey.values.length,
                  ),
                  const SizedBox(height: 16),
                  for (final key in AchievementKey.values)
                    Card(
                      child: ListTile(
                        leading: Icon(
                          unlocked.containsKey(key)
                              ? Icons.emoji_events
                              : Icons.lock_outline,
                        ),
                        title: Text(triviaAchievementLabel(l, key)),
                        subtitle: Text(
                          '${_description(l, key)}\n${unlocked[key] == null ? l.triviaAchievementLocked : l.triviaAchievementDate(DateFormat.yMMMd(locale).format(unlocked[key]!.unlockedAt.toLocal()))}',
                        ),
                        isThreeLine: true,
                      ),
                    ),
                ],
              );
            },
          ),
    );
  }
}

String _description(AppLocalizations l, AchievementKey key) => switch (key) {
  AchievementKey.firstGame => l.triviaGoalFirst,
  AchievementKey.streakOfFive => l.triviaGoalStreak,
  AchievementKey.perfectGame => l.triviaGoalPerfect,
  AchievementKey.lightningAnswer => l.triviaGoalLightning,
  AchievementKey.tenGames => l.triviaGoalTen,
  AchievementKey.twoThousandPoints => l.triviaGoalPoints,
};
