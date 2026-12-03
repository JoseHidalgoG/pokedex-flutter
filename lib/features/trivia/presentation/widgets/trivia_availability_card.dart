import 'package:flutter/material.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_availability.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';

class TriviaAvailabilityCard extends StatelessWidget {
  const TriviaAvailabilityCard({
    super.key,
    required this.availability,
    required this.onGoCatalog,
    this.onPlay,
  });
  final TriviaAvailability availability;
  final VoidCallback onGoCatalog;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final ready = availability.canStart;
    final message = ready
        ? (availability.isOnline
              ? l10n.triviaOnlineReady
              : l10n.triviaOfflineReady)
        : (availability.isOnline
              ? l10n.triviaMissingCatalog
              : l10n.triviaMissingImages(availability.missingOfflineArtwork));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(availability.isOnline ? Icons.wifi : Icons.wifi_off, size: 32),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              key: const ValueKey('trivia-play'),
              onPressed: ready ? onPlay : null,
              child: Text(l10n.triviaPlay),
            ),
            if (!ready)
              OutlinedButton(
                onPressed: onGoCatalog,
                child: Text(l10n.triviaGoCatalog),
              ),
          ],
        ),
      ),
    );
  }
}
