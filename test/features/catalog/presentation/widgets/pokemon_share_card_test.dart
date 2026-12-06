import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/features/catalog/domain/entities/pokemon_detail.dart';
import 'package:pokedex_flutter/features/catalog/presentation/widgets/share/pokemon_share_card.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';

import '../../fakes/pikachu_detail.dart';

void main() {
  Future<void> pumpCard(
    WidgetTester tester,
    PokemonDetail detail, {
    Locale locale = const Locale('es'),
    Brightness brightness = Brightness.light,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        theme: ThemeData(brightness: brightness),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Center(
              child: PokemonShareCard(
                detail: detail,
                artwork: const Icon(Icons.catching_pokemon),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('card shows identity and all base stats in Spanish', (
    tester,
  ) async {
    await pumpCard(tester, pikachuDetail);
    expect(find.text('Pikachu'), findsOneWidget);
    expect(find.text('#0025'), findsOneWidget);
    expect(find.text('Eléctrico'), findsOneWidget);
    expect(find.text('PS'), findsOneWidget);
    expect(find.text('320'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(6));
    expect(tester.takeException(), isNull);
  });

  testWidgets('card uses English and dark theme', (tester) async {
    await pumpCard(
      tester,
      pikachuDetail,
      locale: const Locale('en'),
      brightness: Brightness.dark,
    );
    expect(find.text('Stats'), findsOneWidget);
    expect(find.text('Electric'), findsOneWidget);
    expect(find.text('320'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing stats are not invented', (tester) async {
    await pumpCard(tester, const PokemonDetail(pokemon: pikachu));
    expect(find.text('Sin datos'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('Total'), findsNothing);
  });
}
