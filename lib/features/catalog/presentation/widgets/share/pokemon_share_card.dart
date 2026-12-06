import 'package:flutter/material.dart';
import 'package:pokedex_flutter/features/catalog/domain/entities/pokemon_detail.dart';
import 'package:pokedex_flutter/features/catalog/presentation/texts/pokemon_texts.dart';
import 'package:pokedex_flutter/features/catalog/presentation/theme/detail_color_scheme.dart';
import 'package:pokedex_flutter/features/catalog/presentation/widgets/pokemon_type_chip.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';

class PokemonShareCard extends StatelessWidget {
  const PokemonShareCard({
    super.key,
    required this.detail,
    required this.artwork,
  });

  final PokemonDetail detail;
  final Widget artwork;

  @override
  Widget build(BuildContext context) {
    final pokemon = detail.pokemon;
    final theme = detailThemeOf(Theme.of(context), pokemon.typeNames);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Theme(
      data: theme,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Material(
          color: colors.surface,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  pokedexNumberOf(pokemon.id),
                  textAlign: TextAlign.end,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(dimension: 160, child: artwork),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  displayNameOf(pokemon.name),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final type in pokemon.typeNames)
                      PokemonTypeChip(typeName: type),
                  ],
                ),
                const Divider(height: 24),
                Text(
                  l10n.detailTabStats,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                if (detail.baseStats.isEmpty)
                  Text(
                    l10n.detailNoData,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                for (final stat in detail.baseStats)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                localizedStatName(stat.stat, l10n),
                                style: TextStyle(color: colors.onSurface),
                              ),
                            ),
                            Text(
                              '${stat.value}',
                              style: TextStyle(
                                color: colors.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        LinearProgressIndicator(
                          value: stat.fractionOfMaximum
                              .clamp(0.0, 1.0)
                              .toDouble(),
                          minHeight: 6,
                          color: colors.primary,
                          backgroundColor: colors.surfaceContainerHighest,
                        ),
                      ],
                    ),
                  ),
                if (detail.baseStatTotal case final total?) ...[
                  const Divider(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.detailStatTotal,
                          style: TextStyle(color: colors.onSurface),
                        ),
                      ),
                      Text(
                        '$total',
                        style: TextStyle(
                          color: colors.onSurface,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  'Pokédex Flutter',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
