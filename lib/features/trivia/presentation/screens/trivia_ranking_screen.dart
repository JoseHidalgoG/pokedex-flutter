import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';
import 'package:pokedex_flutter/features/trivia/presentation/providers/trivia_providers.dart';
import 'package:pokedex_flutter/features/trivia/domain/trivia_rules.dart';

class TriviaRankingScreen extends ConsumerWidget {
  const TriviaRankingScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final ranking = ref.watch(triviaRankingProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.triviaRanking)),
      body: ranking.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.triviaHistoryError),
              TextButton(
                onPressed: () => ref.invalidate(triviaRankingProvider),
                child: Text(l.retry),
              ),
            ],
          ),
        ),
        data: (rows) => rows.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l.triviaRankingEmpty,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: rows.length > TriviaRules.rankingLimit
                    ? TriviaRules.rankingLimit
                    : rows.length,
                itemBuilder: (context, index) {
                  final r = rows[index];
                  final seconds = NumberFormat.decimalPatternDigits(
                    locale: locale,
                    decimalDigits: 1,
                  ).format(r.durationMs / 1000);
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(child: Text('${index + 1}')),
                      title: Text(l.triviaRankingScore(r.score)),
                      subtitle: Text(
                        '${l.triviaRankingDetails(r.correctAnswers, r.totalQuestions, seconds)}\n${DateFormat.yMMMd(locale).add_jm().format(r.playedAt.toLocal())}',
                      ),
                      isThreeLine: true,
                    ),
                  );
                },
              ),
      ),
    );
  }
}
