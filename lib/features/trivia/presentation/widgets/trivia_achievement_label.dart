import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/achievement.dart';

String triviaAchievementLabel(AppLocalizations l, AchievementKey key) =>
    switch (key) {
      AchievementKey.firstGame => l.triviaAchievementFirstGame,
      AchievementKey.streakOfFive => l.triviaAchievementStreakOfFive,
      AchievementKey.perfectGame => l.triviaAchievementPerfectGame,
      AchievementKey.lightningAnswer => l.triviaAchievementLightningAnswer,
      AchievementKey.tenGames => l.triviaAchievementTenGames,
      AchievementKey.twoThousandPoints => l.triviaAchievementTwoThousandPoints,
    };
