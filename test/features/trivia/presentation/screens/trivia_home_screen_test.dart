import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_availability.dart';
import 'package:pokedex_flutter/features/trivia/domain/entities/trivia_candidates.dart';
import 'package:pokedex_flutter/features/trivia/presentation/providers/trivia_providers.dart';
import 'package:pokedex_flutter/features/trivia/presentation/screens/trivia_home_screen.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';

TriviaCandidates candidates(bool online, int count, int saved) =>
    TriviaCandidates(
      availability: TriviaAvailability(
        isOnline: online,
        catalogCount: count,
        savedArtworkCount: saved,
      ),
      pokemon: [],
    );

void main() {
  Future<void> pump(
    WidgetTester tester,
    Future<TriviaCandidates> Function() load, {
    Locale locale = const Locale('es'),
    VoidCallback? onCatalog,
    VoidCallback? onPlay,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [triviaCandidatesProvider.overrideWith((ref) => load())],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TriviaHomeScreen(
            onGoCatalog: onCatalog ?? () {},
            onPlay: onPlay,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('online ready', (tester) async {
    var played = false;
    await pump(
      tester,
      () async => candidates(true, 10, 0),
      onPlay: () => played = true,
    );
    expect(find.text('Disponible en línea'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('trivia-play')));
    await tester.tap(find.byKey(const ValueKey('trivia-play')));
    expect(played, isTrue);
  });
  testWidgets('offline ready', (tester) async {
    await pump(tester, () async => candidates(false, 20, 20));
    expect(find.text('Disponible sin conexión'), findsOneWidget);
  });
  testWidgets('offline missing images', (tester) async {
    await pump(tester, () async => candidates(false, 20, 13));
    expect(
      find.text('Te faltan 7 imágenes para jugar sin conexión.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('trivia-play')))
          .onPressed,
      isNull,
    );
  });
  testWidgets('online missing catalog', (tester) async {
    await pump(tester, () async => candidates(true, 9, 0));
    expect(find.text('Sincroniza el catálogo para comenzar.'), findsOneWidget);
  });
  testWidgets('loading', (tester) async {
    final pending = Completer<TriviaCandidates>();
    await pump(tester, () => pending.future);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete(candidates(true, 10, 0));
    await tester.pump();
  });
  testWidgets('error and retry', (tester) async {
    var calls = 0;
    await pump(tester, () async {
      if (++calls == 1) throw StateError('load');
      return candidates(true, 10, 0);
    });
    expect(
      find.text('No se pudo comprobar la disponibilidad.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Disponible en línea'), findsOneWidget);
  });
  testWidgets('go to catalog', (tester) async {
    var opened = false;
    await pump(
      tester,
      () async => candidates(false, 20, 0),
      onCatalog: () => opened = true,
    );
    await tester.ensureVisible(find.text('Ir al catálogo'));
    await tester.tap(find.text('Ir al catálogo'));
    expect(opened, isTrue);
  });
  testWidgets('English localization', (tester) async {
    await pump(
      tester,
      () async => candidates(true, 10, 0),
      locale: const Locale('en'),
    );
    expect(find.text('Who is that Pokémon?'), findsOneWidget);
    expect(find.text('Available online'), findsOneWidget);
  });
}
