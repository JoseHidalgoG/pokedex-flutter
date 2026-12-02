import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pokedex_flutter/features/catalog/data/repositories/catalog_query_repository_impl.dart';
import 'package:pokedex_flutter/features/catalog/presentation/texts/detail_texts.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';

import 'support/app_screens.dart';
import 'support/offline_app.dart';
import 'support/stored_data.dart';
import 'support/waiting.dart';

const _charSearchResults = ['charmander', 'charmeleon', 'charizard'];

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'PA-04: tras reiniciar sin conexión se conservan el idioma, el tema, '
    'la búsqueda, los favoritos y el detalle guardado',
    (tester) async {
      final pikachuSeenOnlineAt = DateTime.now().subtract(
        const Duration(days: 2),
      );

      final closedApp = await withOfflineApp(
        tester,
        storedData: (database) async {
          await storeCatalogAndTypeTableSyncedNow(database);
          await database.pokemonDetailDao.saveDetail(
            pikachuDetail,
            savedAt: pikachuSeenOnlineAt,
          );
        },
        use: (app) async {
          await tester.pumpUntilFound(
            bannerTitled(shownTexts(tester).bannerOffline),
          );
          await markFavoriteInList(tester, 'Bulbasaur');
          await markFavoriteInList(tester, 'Pikachu');
          await searchCatalog(tester, 'char');
          await pumpUntilListed(tester, _charSearchResults);

          await openTab(tester, shownTexts(tester).navigationSettings);
          await chooseLanguage(tester, shownTexts(tester).englishOption);
          await tester.pumpUntil(
            () => shownApp(tester).locale == const Locale('en'),
            description: 'la app pasa a inglés',
          );
          await chooseTheme(tester, shownTexts(tester).darkTheme);
          await tester.pumpUntil(
            () => shownApp(tester).themeMode == ThemeMode.dark,
            description: 'la app pasa al tema oscuro',
          );
          final savedQuery = CatalogQueryRepositoryImpl(
            app.database.userPreferencesDao,
          );
          await tester.pumpUntil(
            () async => (await savedQuery.load()).query.search == 'char',
            description: 'la búsqueda queda guardada',
          );

          await app.restart();

          final english = lookupAppLocalizations(const Locale('en'));
          await tester.pumpUntil(
            () =>
                shownApp(tester).locale == const Locale('en') &&
                shownApp(tester).themeMode == ThemeMode.dark &&
                shownTheme(tester).brightness == Brightness.dark,
            description: 'el idioma y el tema guardados se aplican al abrir',
          );
          await tester.pumpUntilFound(bannerTitled(english.bannerOffline));

          await pumpUntilListed(tester, _charSearchResults);
          await showCatalogSearch(tester);
          expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            'char',
          );

          await openTab(tester, english.navigationFavorites);
          await pumpUntilListedInAnyOrder(tester, {'bulbasaur', 'pikachu'});

          await openDetailOf(tester, 'Pikachu');
          await tester.pumpUntilFound(
            find.text(
              english.detailLocalData(
                shortDateTimeOf(pikachuSeenOnlineAt, 'en'),
              ),
            ),
          );
        },
      );

      expect(closedApp.pokeApi.attemptedRequests, isEmpty);
    },
  );
}
