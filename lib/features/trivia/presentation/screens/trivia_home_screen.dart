import 'package:flutter/material.dart';
import 'package:pokedex_flutter/features/trivia/presentation/screens/trivia_game_screen.dart';
import 'package:pokedex_flutter/features/trivia/presentation/screens/trivia_ranking_screen.dart';
import 'package:pokedex_flutter/features/trivia/presentation/screens/trivia_achievements_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pokedex_flutter/features/trivia/presentation/providers/trivia_providers.dart';
import 'package:pokedex_flutter/features/trivia/presentation/widgets/trivia_availability_card.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';

class TriviaHomeScreen extends ConsumerWidget {
  const TriviaHomeScreen({
    super.key,
    required this.onGoCatalog,
    this.active = true,
    this.onPlay,
  });
  final VoidCallback onGoCatalog;
  final bool active;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    if (!active) return const SizedBox.shrink();
    final candidates = ref.watch(triviaCandidatesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navigationTrivia), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(
            Icons.quiz_outlined,
            size: 72,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.triviaGuess,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(l10n.triviaIntro, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Text(l10n.triviaRules, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          candidates.when(
            data: (data) => TriviaAvailabilityCard(
              availability: data.availability,
              onGoCatalog: onGoCatalog,
              onPlay:
                  onPlay ??
                  () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const TriviaGameScreen(),
                      ),
                    );
                    if (context.mounted) {
                      ref.invalidate(triviaCandidatesProvider);
                    }
                  },
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Column(
              children: [
                Text(l10n.triviaAvailabilityError),
                OutlinedButton(
                  onPressed: () => ref.invalidate(triviaCandidatesProvider),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const TriviaRankingScreen(),
              ),
            ),
            icon: const Icon(Icons.emoji_events_outlined),
            label: Text(l10n.triviaRanking),
          ),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const TriviaAchievementsScreen(),
              ),
            ),
            icon: const Icon(Icons.military_tech_outlined),
            label: Text(l10n.triviaAchievements),
          ),
        ],
      ),
    );
  }
}
