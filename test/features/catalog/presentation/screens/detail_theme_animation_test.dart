import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/core/share/share_text_provider.dart';
import 'package:pokedex_flutter/features/catalog/domain/entities/pokemon.dart';
import 'package:pokedex_flutter/features/catalog/presentation/providers/pokemon_detail_providers.dart';
import 'package:pokedex_flutter/features/catalog/presentation/screens/pokemon_detail_screen.dart';
import 'package:pokedex_flutter/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';

import '../../../favorites/fakes/fake_favorites_repository.dart';
import '../../fakes/fake_pokemon_detail_repository.dart';
import '../../fakes/pikachu_detail.dart';

void main() {
  late FakePokemonDetailRepository detailRepository;
  late FakeFavoritesRepository favoritesRepository;
  late List<String> sharedTexts;

  setUp(() {
    detailRepository = FakePokemonDetailRepository();
    favoritesRepository = FakeFavoritesRepository();
    sharedTexts = [];
  });

  tearDown(() async {
    await detailRepository.dispose();
    await favoritesRepository.dispose();
  });

  Future<void> pumpDetail(
    WidgetTester tester, {
    Pokemon pokemon = pikachu,
    Locale locale = const Locale('es'),
    ThemeData? theme,
    bool reduced = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pokemonDetailRepositoryProvider.overrideWithValue(detailRepository),
          favoritesRepositoryProvider.overrideWith(
            (ref) => favoritesRepository,
          ),
          shareTextProvider.overrideWithValue((
            text, {
            required subject,
            origin,
          }) async {
            sharedTexts.add(text);
          }),
        ],
        child: MaterialApp(
          locale: locale,
          theme: theme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!,
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PokemonDetailScreen(pokemon: pokemon),
        ),
      ),
    );
    await tester.pump();
  }

  for (final reduced in [false, true]) {
    testWidgets('detail theme duration, reduced=$reduced', (tester) async {
      await pumpDetail(tester, reduced: reduced);
      final theme = find
          .descendant(
            of: find.byType(PokemonDetailScreen),
            matching: find.byType(AnimatedTheme),
          )
          .first;
      expect(
        tester.widget<AnimatedTheme>(theme).duration,
        reduced ? Duration.zero : kThemeAnimationDuration,
      );
    });
  }
}
