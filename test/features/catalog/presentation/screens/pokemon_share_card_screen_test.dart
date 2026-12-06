import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/core/share/share_image_provider.dart';
import 'package:pokedex_flutter/features/catalog/presentation/providers/share_card_artwork_provider.dart';
import 'package:pokedex_flutter/features/catalog/presentation/screens/pokemon_share_card_screen.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';

import '../../fakes/pikachu_detail.dart';

void main() {
  testWidgets('unavailable artwork disables sharing and can be retried', (
    tester,
  ) async {
    var attempts = 0;
    var shares = 0;
    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          shareCardArtworkProvider.overrideWith((ref, url) async {
            attempts++;
            throw StateError('Unavailable');
          }),
          shareImageProvider.overrideWithValue((
            png, {
            required filename,
            origin,
          }) async {
            shares++;
          }),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PokemonShareCardScreen(detail: pikachuDetail),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    final l10n = AppLocalizations.of(
      tester.element(find.byType(PokemonShareCardScreen)),
    )!;
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    final before = attempts;
    await tester.tap(find.text(l10n.retry));
    await tester.pump();
    await tester.pump();
    expect(attempts, greaterThan(before));
    expect(shares, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
