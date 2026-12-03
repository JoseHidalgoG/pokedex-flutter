import 'package:pokedex_flutter/features/trivia/domain/trivia_rules.dart';

class TriviaAvailability {
  TriviaAvailability({
    required this.isOnline,
    required this.catalogCount,
    required this.savedArtworkCount,
  }) {
    if (catalogCount < 0 ||
        savedArtworkCount < 0 ||
        savedArtworkCount > catalogCount) {
      throw ArgumentError('Invalid candidate counts.');
    }
  }

  final bool isOnline;
  final int catalogCount;
  final int savedArtworkCount;

  int get missingOfflineArtwork =>
      savedArtworkCount >= TriviaRules.offlineMinimum
      ? 0
      : TriviaRules.offlineMinimum - savedArtworkCount;

  bool get canStart => isOnline
      ? catalogCount >= TriviaRules.questionsPerGame
      : missingOfflineArtwork == 0;
}
