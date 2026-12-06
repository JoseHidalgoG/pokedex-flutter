import 'package:flutter/material.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_availability.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_candidates.dart';
import 'package:pokedex_flutter/features/trivia/presentation/providers/trivia_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pokedex_flutter/core/sync/domain/sync_status.dart';
import 'package:pokedex_flutter/features/catalog/domain/entities/pokemon.dart';
import 'package:pokedex_flutter/features/catalog/presentation/providers/catalog_providers.dart';
import 'package:pokedex_flutter/features/navigation/presentation/screens/main_navigation_screen.dart';
import 'package:pokedex_flutter/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:pokedex_flutter/features/settings/presentation/providers/settings_providers.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';
import 'package:pokedex_flutter/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:pokedex_flutter/features/favorites/presentation/screens/favorites_screen.dart';
import 'package:pokedex_flutter/features/catalog/presentation/widgets/pokemon_artwork_hero_tag.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import 'package:pokedex_flutter/features/catalog/presentation/providers/catalog_query_providers.dart';
import 'package:pokedex_flutter/features/catalog/domain/entities/catalog_progress.dart';

import '../../../catalog/fakes/fake_catalog_query_repository.dart';
import '../../../favorites/fakes/fake_favorites_repository.dart';
import '../../../settings/fakes/fake_settings_repository.dart';

void main() {
  const pikachu = Pokemon(
    id: 25,
    name: 'pikachu',
    imageUrl: '',
    typeNames: ['electric'],
  );

  List<Override> navigationOverrides(
    List<Pokemon> pokemon, {
    required Locale locale,
  }) {
    return [
      triviaCandidatesProvider.overrideWith(
        (ref) async => TriviaCandidates(
          availability: TriviaAvailability(
            isOnline: true,
            catalogCount: pokemon.length,
            savedArtworkCount: 0,
          ),
          pokemon: [],
        ),
      ),
      catalogQueryRepositoryProvider.overrideWithValue(
        FakeCatalogQueryRepository(),
      ),

      catalogProgressProvider.overrideWith(
        (ref) => Stream.value(
          CatalogProgress(
            savedCount: pokemon.length,
            totalCount: pokemon.length,
            isComplete: true,
          ),
        ),
      ),

      filteredCatalogPageProvider.overrideWith((ref, request) {
        final offset = request.page * request.pageSize;

        return Stream.value(
          pokemon.skip(offset).take(request.pageSize).toList(),
        );
      }),

      filteredCatalogCountProvider.overrideWith(
        (ref, query) => Stream.value(pokemon.length),
      ),

      catalogSyncStatusProvider.overrideWith(
        (ref) => Stream.value(const SyncIdle()),
      ),

      favoritesRepositoryProvider.overrideWith(
        (ref) => FakeFavoritesRepository(),
      ),

      languageProvider.overrideWith((ref) => Stream.value(locale.languageCode)),

      themeProvider.overrideWith((ref) => Stream.value('system')),
      settingsRepositoryProvider.overrideWith(
        (ref) => FakeSettingsRepository(),
      ),
    ];
  }

  Future<void> pumpNavigation(
    WidgetTester tester, {
    Locale locale = const Locale('es'),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: navigationOverrides([pikachu], locale: locale),
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const MainNavigationScreen(),
        ),
      ),
    );

    await tester.pump();
    await tester.pump();
    await tester.pump();
  }

  testWidgets('muestra los cuatro destinos de navegación', (tester) async {
    await pumpNavigation(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(4));

    expect(find.text('Catálogo'), findsOneWidget);
    expect(find.text('Favoritos'), findsOneWidget);
    expect(find.text('Trivia'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);
  });

  testWidgets('inicia en la pestaña de catálogo', (tester) async {
    await pumpNavigation(tester);

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 0);
    expect(find.text('Pikachu'), findsOneWidget);
  });

  testWidgets('permite navegar a Trivia', (tester) async {
    await pumpNavigation(tester);

    await tester.tap(find.text('Trivia').first);
    await tester.pump();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 2);
    expect(find.text('¿Quién es ese Pokémon?'), findsOneWidget);
  });

  testWidgets('permite navegar a Ajustes', (tester) async {
    await pumpNavigation(tester);

    await tester.tap(find.text('Ajustes'));
    await tester.pump();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 3);
    expect(find.text('Idioma'), findsOneWidget);
  });

  testWidgets('muestra las etiquetas de navegación en inglés', (tester) async {
    await pumpNavigation(tester, locale: const Locale('en'));

    expect(find.text('Catalog'), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('Trivia'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    expect(find.text('Catálogo'), findsNothing);
    expect(find.text('Favoritos'), findsNothing);
    expect(find.text('Ajustes'), findsNothing);
  });

  testWidgets('conserva la página del catálogo al cambiar de pestaña', (
    tester,
  ) async {
    final pokemon = List.generate(
      51,
      (index) => Pokemon(
        id: index + 1,
        name: 'pokemon${index + 1}',
        imageUrl: '',
        typeNames: const ['normal'],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: navigationOverrides(pokemon, locale: const Locale('es')),
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MainNavigationScreen(),
        ),
      ),
    );

    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(find.text('#0001'), findsOneWidget);

    final catalogScrollable = find.descendant(
      of: find.byType(CatalogScreen),
      matching: find.byType(Scrollable),
    );

    final nextPageFinder = find.byTooltip('Página siguiente');

    await tester.scrollUntilVisible(
      nextPageFinder,
      400,
      scrollable: catalogScrollable,
      maxScrolls: 100,
    );

    await tester.ensureVisible(nextPageFinder);
    await tester.pumpAndSettle();

    await tester.tap(nextPageFinder);
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(find.text('#0051'), findsOneWidget);

    await tester.tap(find.text('Trivia').first);
    await tester.pump();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 2);

    await tester.tap(find.text('Catálogo'));
    await tester.pump();

    expect(find.text('#0051'), findsOneWidget);
    expect(find.text('#0001'), findsNothing);

    final updatedNavigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(updatedNavigationBar.selectedIndex, 0);
  });

  testWidgets('el botón Atrás regresa a Catálogo desde Trivia', (tester) async {
    await pumpNavigation(tester);

    await tester.tap(find.text('Trivia').first);
    await tester.pump();

    var navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 2);
    expect(find.text('¿Quién es ese Pokémon?'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();

    navigationBar = tester.widget<NavigationBar>(find.byType(NavigationBar));

    expect(navigationBar.selectedIndex, 0);
    expect(find.text('Pikachu'), findsOneWidget);
  });
  testWidgets('habilita Hero solo en la pestaña de lista activa', (
    tester,
  ) async {
    await pumpNavigation(tester);

    bool enabledFor(Type screen) {
      return tester
          .widget<HeroMode>(
            find
                .ancestor(
                  of: find.byType(screen, skipOffstage: false),
                  matching: find.byType(HeroMode, skipOffstage: false),
                )
                .first,
          )
          .enabled;
    }

    expect(enabledFor(CatalogScreen), isTrue);
    expect(enabledFor(FavoritesScreen), isFalse);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Hero && widget.tag == pokemonArtworkHeroTag(25),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Favoritos'));
    await tester.pump();
    expect(enabledFor(CatalogScreen), isFalse);
    expect(enabledFor(FavoritesScreen), isTrue);

    await tester.tap(find.text('Trivia').first);
    await tester.pump();
    expect(enabledFor(CatalogScreen), isFalse);
    expect(enabledFor(FavoritesScreen), isFalse);
    expect(tester.takeException(), isNull);
  });
}
