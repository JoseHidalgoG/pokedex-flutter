import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pokedex_flutter/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:pokedex_flutter/features/favorites/presentation/widgets/favorite_button.dart';

import '../../fakes/fake_favorites_repository.dart';

Widget host(Widget child, bool reduced) => MaterialApp(
  locale: const Locale('es'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
    child: child!,
  ),
  home: Scaffold(body: child),
);

void main() {
  for (final reduced in [false, true]) {
    testWidgets('favorite scale, reduced=$reduced', (tester) async {
      final repo = FakeFavoritesRepository();
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              favoritesRepositoryProvider.overrideWith((ref) => repo),
            ],
            child: host(const FavoriteButton(pokemonId: 25), reduced),
          ),
        );
        await tester.pump();
        double scale() => tester
            .widget<ScaleTransition>(
              find.descendant(
                of: find.byType(FavoriteButton),
                matching: find.byType(ScaleTransition),
              ),
            )
            .scale
            .value;
        expect(scale(), 1);
        await tester.tap(find.byTooltip('Agregar a favoritos'));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 112));
        expect(await repo.isFavorite(25), isTrue);
        expect(scale(), reduced ? equals(1.0) : greaterThan(1.0));
        await tester.pump(const Duration(milliseconds: 280));
        expect(scale(), closeTo(1, 0.001));
        await tester.tap(find.byTooltip('Quitar de favoritos'));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 112));
        expect(await repo.isFavorite(25), isFalse);
        expect(scale(), reduced ? equals(1.0) : lessThan(1.0));
        await tester.pump(const Duration(milliseconds: 280));
        expect(scale(), closeTo(1, 0.001));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await repo.dispose();
      }
    });
  }
}
