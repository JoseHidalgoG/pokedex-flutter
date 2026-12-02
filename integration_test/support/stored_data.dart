import 'package:pokedex_flutter/core/database/app_database.dart';
import 'package:pokedex_flutter/features/catalog/data/local/catalog_entry.dart';
import 'package:pokedex_flutter/features/catalog/data/local/detail_entry.dart';
import 'package:pokedex_flutter/features/catalog/data/local/type_efficacy_entry.dart';

const _noImageUrl = '';
const _firstGeneration = 1;
const _pikachuEvolutionChainId = 10;

const _firstSixtyPokemon = <({int id, String name, List<String> types})>[
  (id: 1, name: 'bulbasaur', types: ['grass', 'poison']),
  (id: 2, name: 'ivysaur', types: ['grass', 'poison']),
  (id: 3, name: 'venusaur', types: ['grass', 'poison']),
  (id: 4, name: 'charmander', types: ['fire']),
  (id: 5, name: 'charmeleon', types: ['fire']),
  (id: 6, name: 'charizard', types: ['fire', 'flying']),
  (id: 7, name: 'squirtle', types: ['water']),
  (id: 8, name: 'wartortle', types: ['water']),
  (id: 9, name: 'blastoise', types: ['water']),
  (id: 10, name: 'caterpie', types: ['bug']),
  (id: 11, name: 'metapod', types: ['bug']),
  (id: 12, name: 'butterfree', types: ['bug', 'flying']),
  (id: 13, name: 'weedle', types: ['bug', 'poison']),
  (id: 14, name: 'kakuna', types: ['bug', 'poison']),
  (id: 15, name: 'beedrill', types: ['bug', 'poison']),
  (id: 16, name: 'pidgey', types: ['normal', 'flying']),
  (id: 17, name: 'pidgeotto', types: ['normal', 'flying']),
  (id: 18, name: 'pidgeot', types: ['normal', 'flying']),
  (id: 19, name: 'rattata', types: ['normal']),
  (id: 20, name: 'raticate', types: ['normal']),
  (id: 21, name: 'spearow', types: ['normal', 'flying']),
  (id: 22, name: 'fearow', types: ['normal', 'flying']),
  (id: 23, name: 'ekans', types: ['poison']),
  (id: 24, name: 'arbok', types: ['poison']),
  (id: 25, name: 'pikachu', types: ['electric']),
  (id: 26, name: 'raichu', types: ['electric']),
  (id: 27, name: 'sandshrew', types: ['ground']),
  (id: 28, name: 'sandslash', types: ['ground']),
  (id: 29, name: 'nidoran-f', types: ['poison']),
  (id: 30, name: 'nidorina', types: ['poison']),
  (id: 31, name: 'nidoqueen', types: ['poison', 'ground']),
  (id: 32, name: 'nidoran-m', types: ['poison']),
  (id: 33, name: 'nidorino', types: ['poison']),
  (id: 34, name: 'nidoking', types: ['poison', 'ground']),
  (id: 35, name: 'clefairy', types: ['fairy']),
  (id: 36, name: 'clefable', types: ['fairy']),
  (id: 37, name: 'vulpix', types: ['fire']),
  (id: 38, name: 'ninetales', types: ['fire']),
  (id: 39, name: 'jigglypuff', types: ['normal', 'fairy']),
  (id: 40, name: 'wigglytuff', types: ['normal', 'fairy']),
  (id: 41, name: 'zubat', types: ['poison', 'flying']),
  (id: 42, name: 'golbat', types: ['poison', 'flying']),
  (id: 43, name: 'oddish', types: ['grass', 'poison']),
  (id: 44, name: 'gloom', types: ['grass', 'poison']),
  (id: 45, name: 'vileplume', types: ['grass', 'poison']),
  (id: 46, name: 'paras', types: ['bug', 'grass']),
  (id: 47, name: 'parasect', types: ['bug', 'grass']),
  (id: 48, name: 'venonat', types: ['bug', 'poison']),
  (id: 49, name: 'venomoth', types: ['bug', 'poison']),
  (id: 50, name: 'diglett', types: ['ground']),
  (id: 51, name: 'dugtrio', types: ['ground']),
  (id: 52, name: 'meowth', types: ['normal']),
  (id: 53, name: 'persian', types: ['normal']),
  (id: 54, name: 'psyduck', types: ['water']),
  (id: 55, name: 'golduck', types: ['water']),
  (id: 56, name: 'mankey', types: ['fighting']),
  (id: 57, name: 'primeape', types: ['fighting']),
  (id: 58, name: 'growlithe', types: ['fire']),
  (id: 59, name: 'arcanine', types: ['fire']),
  (id: 60, name: 'poliwag', types: ['water']),
];

final _storedCatalog = [
  for (final pokemon in _firstSixtyPokemon)
    CatalogEntry(
      id: pokemon.id,
      name: pokemon.name,
      imageUrl: _noImageUrl,
      typeNames: pokemon.types,
      speciesId: pokemon.id,
      generationId: _firstGeneration,
    ),
];

const _defendingTypesInColumnOrder = [
  'normal',
  'fighting',
  'flying',
  'poison',
  'ground',
  'rock',
  'bug',
  'ghost',
  'steel',
  'fire',
  'water',
  'grass',
  'electric',
  'psychic',
  'ice',
  'dragon',
  'dark',
  'fairy',
];

const _typeChartRowsByAttackingType = {
  'normal': '11111½10½111111111',
  'fighting': '21½½12½021111½212½',
  'flying': '12111½21½112½11111',
  'poison': '111½½½1½0112111112',
  'ground': '110212½1221½211111',
  'rock': '1½21½121½211112111',
  'bug': '1½½½111½½½1212112½',
  'ghost': '0111111211111211½1',
  'steel': '11111211½½½1½12112',
  'fire': '11111½212½½2112½11',
  'water': '1111221112½½111½11',
  'grass': '11½½22½1½½2½111½11',
  'electric': '11210111112½½11½11',
  'psychic': '12121111½1111½1101',
  'ice': '11212111½½½211½211',
  'dragon': '11111111½111111210',
  'dark': '1½11111211111211½½',
  'fairy': '121½1111½½11111221',
};

const _damageFactorOfChartSymbol = {'0': 0, '½': 50, '1': 100, '2': 200};

final _storedTypeTable = [
  for (final MapEntry(key: attackingType, value: chartRow)
      in _typeChartRowsByAttackingType.entries)
    for (final (column, defendingType) in _defendingTypesInColumnOrder.indexed)
      TypeEfficacyEntry(
        attackingType: attackingType,
        defendingType: defendingType,
        damageFactor: _damageFactorOfChartSymbol[chartRow[column]]!,
      ),
];

Future<void> storeCatalogAndTypeTableSyncedNow(AppDatabase database) async {
  final syncedAt = DateTime.now();
  await database.catalogDao.saveCatalogPage(
    entries: _storedCatalog,
    nextOffset: _storedCatalog.length,
    isComplete: true,
    savedAt: syncedAt,
    totalCount: _storedCatalog.length,
  );
  await database.pokemonDetailDao.replaceTypeEfficacy(
    _storedTypeTable,
    savedAt: syncedAt,
  );
}

const _pikachuSpecies = SpeciesEntry(
  id: 25,
  name: 'pikachu',
  generationId: _firstGeneration,
  evolutionChainId: _pikachuEvolutionChainId,
);

const _raichuSpecies = SpeciesEntry(
  id: 26,
  name: 'raichu',
  generationId: _firstGeneration,
  evolutionChainId: _pikachuEvolutionChainId,
);

const pikachuDetail = DetailEntry(
  pokemon: CatalogEntry(
    id: 25,
    name: 'pikachu',
    imageUrl: _noImageUrl,
    typeNames: ['electric'],
    speciesId: 25,
    generationId: _firstGeneration,
    heightDm: 4,
    weightHg: 60,
    baseStats: {
      'hp': 35,
      'attack': 55,
      'defense': 40,
      'special-attack': 50,
      'special-defense': 50,
      'speed': 90,
    },
  ),
  species: _pikachuSpecies,
  eggGroups: ['ground', 'fairy'],
  evolutionChain: [_pikachuSpecies, _raichuSpecies],
  evolutions: [
    EvolutionEntry(
      id: 17,
      chainId: _pikachuEvolutionChainId,
      fromSpeciesId: 25,
      toSpeciesId: 26,
      trigger: 'use-item',
      item: 'thunder-stone',
    ),
  ],
  abilities: [
    AbilityEntry(
      id: 9,
      name: 'Static',
      slot: 1,
      isHidden: false,
      nameEs: 'Electricidad Estática',
    ),
    AbilityEntry(
      id: 31,
      name: 'Lightning Rod',
      slot: 3,
      isHidden: true,
      nameEs: 'Pararrayos',
    ),
  ],
  moveVersionGroup: 'scarlet-violet',
  moves: [
    MoveEntry(
      id: 84,
      name: 'Thunder Shock',
      learnMethod: 'level-up',
      level: 1,
      nameEs: 'Impactrueno',
      typeName: 'electric',
    ),
    MoveEntry(
      id: 85,
      name: 'Thunderbolt',
      learnMethod: 'level-up',
      level: 36,
      nameEs: 'Rayo',
      typeName: 'electric',
    ),
  ],
  gameVersions: ['scarlet', 'violet'],
);
