import 'package:flutter/material.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';
import 'package:pokedex_flutter/features/catalog/domain/entities/pokemon.dart';
import 'package:pokedex_flutter/features/catalog/presentation/widgets/pokemon_type_chip.dart';
import 'package:pokedex_flutter/features/catalog/presentation/widgets/pokemon_cached_image.dart';
import 'package:pokedex_flutter/features/catalog/presentation/widgets/pokemon_artwork_hero_tag.dart';
import 'package:pokedex_flutter/features/favorites/presentation/widgets/favorite_button.dart';

class PokemonListItem extends StatelessWidget {
  const PokemonListItem({
    super.key,
    required this.pokemon,
    required this.onTap,
  });

  final Pokemon pokemon;
  final VoidCallback onTap;

  String get formattedId => '#${pokemon.id.toString().padLeft(4, '0')}';

  @override
  Widget build(BuildContext context) {
    final name = pokemon.name[0].toUpperCase() + pokemon.name.substring(1);
    final artwork = Hero(
      tag: pokemonArtworkHeroTag(pokemon.id),
      child: Semantics(
        image: true,
        label: AppLocalizations.of(context)!.pokemonArtworkLabel(name),
        child: ExcludeSemantics(
          child: PokemonCachedImage(imageUrl: pokemon.imageUrl, size: 76),
        ),
      ),
    );
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final identity = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formattedId,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    pokemon.name[0].toUpperCase() + pokemon.name.substring(1),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: pokemon.typeNames
                        .take(2)
                        .map((type) => PokemonTypeChip(typeName: type))
                        .toList(),
                  ),
                ],
              );
              final favorite = FavoriteButton(pokemonId: pokemon.id);
              if (constraints.maxWidth < 280 ||
                  MediaQuery.textScalerOf(context).scale(16) > 24) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Center(child: artwork)),
                        favorite,
                      ],
                    ),
                    const SizedBox(height: 8),
                    identity,
                  ],
                );
              }
              return Row(
                children: [
                  artwork,
                  const SizedBox(width: 12),
                  Expanded(child: identity),
                  favorite,
                  const Icon(Icons.chevron_right),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
