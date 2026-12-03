import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/achievement.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_result.dart';
import 'package:pokedex_flutter/features/trivia/presentation/providers/trivia_providers.dart';
import 'package:pokedex_flutter/features/trivia/presentation/screens/trivia_ranking_screen.dart';
import 'package:pokedex_flutter/features/trivia/presentation/screens/trivia_achievements_screen.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    List<TriviaResult> rows = const [],
    List<Achievement> achievements = const [],
    Locale locale = const Locale('es'),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          triviaRankingProvider.overrideWith((ref) => Stream.value(rows)),
          triviaAchievementsProvider.overrideWith(
            (ref) => Stream.value(achievements),
          ),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('empty ranking', (tester) async {
    await pump(tester, const TriviaRankingScreen());
    expect(find.text('Todavía no hay partidas registradas.'), findsOneWidget);
  });
  testWidgets('ranking displays persisted scores', (tester) async {
    await pump(
      tester,
      const TriviaRankingScreen(),
      rows: [
        TriviaResult(
          score: 2000,
          correctAnswers: 10,
          totalQuestions: 10,
          durationMs: 50000,
          playedAt: DateTime(2026),
        ),
      ],
    );
    expect(find.text('2000 puntos'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });
  testWidgets('all achievements initially locked', (tester) async {
    await pump(tester, const TriviaAchievementsScreen());
    expect(find.text('0 de 6 logros desbloqueados'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsWidgets);
  });
  testWidgets('unlocked achievement in English', (tester) async {
    await pump(
      tester,
      const TriviaAchievementsScreen(),
      locale: const Locale('en'),
      achievements: [
        Achievement(key: AchievementKey.firstGame, unlockedAt: DateTime(2026)),
      ],
    );
    expect(find.text('1 of 6 achievements unlocked'), findsOneWidget);
    expect(find.byIcon(Icons.emoji_events), findsOneWidget);
  });
}
