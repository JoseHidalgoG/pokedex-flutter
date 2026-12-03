import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/features/catalog/presentation/widgets/pokemon_list_item.dart';
import 'package:pokedex_flutter/features/connectivity/presentation/connectivity_banner.dart';
import 'package:pokedex_flutter/features/navigation/presentation/screens/main_navigation_screen.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';

import 'waiting.dart';

AppLocalizations shownTexts(WidgetTester tester) {
  return AppLocalizations.of(tester.element(find.byType(ConnectivityBanner)))!;
}

MaterialApp shownApp(WidgetTester tester) {
  return tester.widget<MaterialApp>(find.byType(MaterialApp));
}

ThemeData shownTheme(WidgetTester tester) {
  return Theme.of(tester.element(find.byType(MainNavigationScreen)));
}

Finder bannerTitled(String title) {
  return find.descendant(
    of: find.byType(ConnectivityBanner),
    matching: find.text(title),
  );
}

Finder listedPokemonNamed(String shownName) {
  return find.widgetWithText(PokemonListItem, shownName);
}

List<String> listedPokemonNames(WidgetTester tester) {
  return [
    for (final item in tester.widgetList<PokemonListItem>(
      find.byType(PokemonListItem),
    ))
      item.pokemon.name,
  ];
}

Future<void> pumpUntilListed(WidgetTester tester, List<String> names) {
  return tester.pumpUntil(
    () => listEquals(listedPokemonNames(tester), names),
    description: 'la lista muestra $names en ese orden',
    currentState: () => listedPokemonNames(tester),
  );
}

Future<void> pumpUntilListedInAnyOrder(WidgetTester tester, Set<String> names) {
  return tester.pumpUntil(
    () {
      final listed = listedPokemonNames(tester);
      return listed.length == names.length && names.containsAll(listed);
    },
    description: 'la lista muestra $names en cualquier orden',
    currentState: () => listedPokemonNames(tester),
  );
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pump();
}

Future<void> openDetailOf(WidgetTester tester, String shownName) async {
  final item = listedPokemonNamed(shownName);
  await _scrollTo(tester, item);
  await tester.tap(find.descendant(of: item, matching: find.text(shownName)));
  await tester.pumpUntilGone(find.byType(MainNavigationScreen));
}

Future<void> closeDetail(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpUntilFound(find.byType(MainNavigationScreen));
}

Future<void> markFavoriteInList(WidgetTester tester, String shownName) async {
  final texts = shownTexts(tester);
  final item = listedPokemonNamed(shownName);
  await _scrollTo(tester, item);
  await tester.tap(
    find.descendant(of: item, matching: find.byTooltip(texts.addToFavorites)),
  );
  await tester.pumpUntilFound(
    find.descendant(
      of: item,
      matching: find.byTooltip(texts.removeFromFavorites),
    ),
  );
}

Future<void> unmarkFavoriteInList(WidgetTester tester, String shownName) async {
  final texts = shownTexts(tester);
  final item = listedPokemonNamed(shownName);
  await _scrollTo(tester, item);
  final filledHeart = find.descendant(
    of: item,
    matching: find.byTooltip(texts.removeFromFavorites),
  );
  await tester.tap(filledHeart);
  await tester.pumpUntilGone(filledHeart);
}

Future<void> searchCatalog(WidgetTester tester, String search) async {
  await showCatalogSearch(tester);
  await tester.enterText(find.byType(TextField), search);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pump();
}

Future<void> showCatalogSearch(WidgetTester tester) async {
  await tester.tap(find.byTooltip(shownTexts(tester).catalogShowSearch));
  await tester.pumpUntilFound(find.byType(TextField));
}

Future<void> chooseLanguage(WidgetTester tester, String optionLabel) {
  return _chooseInDropdown(
    tester,
    find.byType(DropdownButtonFormField<String>).first,
    optionLabel,
  );
}

Future<void> chooseTheme(WidgetTester tester, String optionLabel) {
  return _chooseInDropdown(
    tester,
    find.byType(DropdownButtonFormField<String>).last,
    optionLabel,
  );
}

Future<void> _chooseInDropdown(
  WidgetTester tester,
  Finder dropdown,
  String optionLabel,
) async {
  await tester.tap(dropdown);
  await tester.pumpUntilFound(find.text(optionLabel));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.text(optionLabel).last);
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _scrollTo(WidgetTester tester, Finder item) async {
  final anyListedPokemon = find.byType(PokemonListItem);
  await tester.pumpUntilFound(anyListedPokemon);
  await tester.scrollUntilVisible(
    item,
    300,
    scrollable: find
        .ancestor(of: anyListedPokemon.first, matching: find.byType(Scrollable))
        .first,
  );
  await tester.pump();
}
