import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pokedex_flutter/features/connectivity/connectivity_providers.dart';
import 'package:pokedex_flutter/features/connectivity/domain/connectivity_status.dart';
import 'package:pokedex_flutter/features/connectivity/presentation/connectivity_banner.dart';
import 'package:pokedex_flutter/core/sync/domain/sync_status.dart';
import 'package:pokedex_flutter/features/catalog/presentation/providers/catalog_providers.dart';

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
    testWidgets('banner color, reduced=$reduced', (tester) async {
      final statuses = StreamController<ConnectivityStatus>.broadcast();
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              connectivityStatusProvider.overrideWith((ref) => statuses.stream),
              catalogSyncStatusProvider.overrideWith(
                (ref) => Stream.value(const SyncIdle()),
              ),
              lastCatalogSyncProvider.overrideWith((ref) async => null),
            ],
            child: host(const ConnectivityBanner(), reduced),
          ),
        );
        statuses.add(ConnectivityStatus.online);
        await tester.pump();
        await tester.pump();
        final animated = find.descendant(
          of: find.byType(ConnectivityBanner),
          matching: find.byType(AnimatedContainer),
        );
        final decorated = find.descendant(
          of: animated,
          matching: find.byType(DecoratedBox),
        );
        Color? color() =>
            (tester.widget<DecoratedBox>(decorated.first).decoration
                    as BoxDecoration)
                .color;
        final scheme = Theme.of(tester.element(animated)).colorScheme;
        final start = scheme.tertiaryContainer;
        final end = scheme.surfaceContainerHighest;
        expect(color(), start);
        statuses.add(ConnectivityStatus.offline);
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Sin conexión'), findsOneWidget);
        if (reduced) {
          expect(color(), end);
        } else {
          expect(color(), isNot(start));
          expect(color(), isNot(end));
        }
        await tester.pump(const Duration(milliseconds: 200));
        expect(color(), end);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        unawaited(statuses.close());
        await tester.pump();
      }
    });
  }
}
