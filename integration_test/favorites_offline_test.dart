import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/app_screens.dart';
import 'support/offline_app.dart';
import 'support/stored_data.dart';
import 'support/waiting.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'PA-06: sin conexión se marcan y desmarcan favoritos desde la lista, '
    'Favoritos y el detalle, y el cambio sobrevive a un reinicio',
    (tester) async {
      final closedApp = await withOfflineApp(
        tester,
        storedData: storeCatalogAndTypeTableSyncedNow,
        use: (app) async {
          final texts = shownTexts(tester);
          await tester.pumpUntilFound(bannerTitled(texts.bannerOffline));

          await markFavoriteInList(tester, 'Bulbasaur');
          await markFavoriteInList(tester, 'Charmander');
          await markFavoriteInList(tester, 'Pikachu');

          await openTab(tester, texts.navigationFavorites);
          await pumpUntilListedInAnyOrder(tester, {
            'bulbasaur',
            'charmander',
            'pikachu',
          });

          await unmarkFavoriteInList(tester, 'Charmander');
          await pumpUntilListedInAnyOrder(tester, {'bulbasaur', 'pikachu'});

          await openDetailOf(tester, 'Pikachu');
          final filledHeart = find.byTooltip(texts.removeFromFavorites);
          await tester.pumpUntilFound(filledHeart);
          await tester.tap(filledHeart);
          await tester.pumpUntilFound(find.byTooltip(texts.addToFavorites));
          await closeDetail(tester);
          await pumpUntilListed(tester, ['bulbasaur']);

          await app.restart();

          await openTab(tester, shownTexts(tester).navigationFavorites);
          await pumpUntilListed(tester, ['bulbasaur']);
        },
      );

      expect(closedApp.pokeApi.attemptedRequests, isEmpty);
    },
  );
}
