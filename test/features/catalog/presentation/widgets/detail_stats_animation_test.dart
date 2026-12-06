import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pokedex_flutter/features/catalog/domain/entities/pokemon_detail.dart';
import 'package:pokedex_flutter/features/catalog/presentation/widgets/detail/detail_stats_tab.dart';

import '../../fakes/pikachu_detail.dart';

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
    testWidgets('stat bars, reduced=$reduced', (tester) async {
      await tester.pumpWidget(
        host(
          DetailStatsTab(
            detailState: AsyncData<PokemonDetail?>(pikachuDetail),
            onRefresh: () async {},
          ),
          reduced,
        ),
      );
      final bars = find.descendant(
        of: find.byType(DetailStatsTab),
        matching: find.byType(FractionallySizedBox),
      );
      double fraction() =>
          tester.widget<FractionallySizedBox>(bars.first).widthFactor!;
      final target = pikachuDetail.baseStats.first.fractionOfMaximum;
      expect(fraction(), closeTo(reduced ? target : 0, 0.001));
      await tester.pump(const Duration(milliseconds: 150));
      if (reduced) {
        expect(fraction(), closeTo(target, 0.001));
      } else {
        expect(fraction(), greaterThan(0));
        expect(fraction(), lessThan(target));
      }
      await tester.pump(const Duration(milliseconds: 300));
      expect(fraction(), closeTo(target, 0.001));
    });
  }
}
