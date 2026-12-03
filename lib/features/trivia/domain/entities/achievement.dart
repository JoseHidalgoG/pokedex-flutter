enum AchievementKey {
  firstGame,
  streakOfFive,
  perfectGame,
  lightningAnswer,
  tenGames,
  twoThousandPoints,
}

class Achievement {
  const Achievement({required this.key, required this.unlockedAt});

  final AchievementKey key;
  final DateTime unlockedAt;
}
