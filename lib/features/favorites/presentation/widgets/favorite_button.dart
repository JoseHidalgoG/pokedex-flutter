import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pokedex_flutter/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';

class FavoriteButton extends ConsumerStatefulWidget {
  const FavoriteButton({super.key, required this.pokemonId});

  final int pokemonId;

  @override
  ConsumerState<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends ConsumerState<FavoriteButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );

    _scale = const AlwaysStoppedAnimation<double>(1.0);
  }

  @override
  void didUpdateWidget(covariant FavoriteButton oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.pokemonId != widget.pokemonId) {
      _controller.reset();
      _scale = const AlwaysStoppedAnimation<double>(1.0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.reset();
      _scale = const AlwaysStoppedAnimation<double>(1.0);
    }
  }

  void _animateFavorite(bool isFavorite) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return;
    }

    final peak = isFavorite ? 1.25 : 0.85;

    setState(() {
      _scale = TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween<double>(
            begin: 1.0,
            end: peak,
          ).chain(CurveTween(curve: Curves.easeOut)),
          weight: 40,
        ),
        TweenSequenceItem(
          tween: Tween<double>(
            begin: peak,
            end: 1.0,
          ).chain(CurveTween(curve: Curves.easeInOut)),
          weight: 60,
        ),
      ]).animate(_controller);
    });

    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final pokemonId = widget.pokemonId;
    final favoriteState = ref.watch(isFavoriteProvider(pokemonId));

    ref.listen<AsyncValue<bool>>(isFavoriteProvider(pokemonId), (
      previous,
      next,
    ) {
      final before = previous?.asData?.value;
      final after = next.asData?.value;

      if (before != null && after != null && before != after) {
        _animateFavorite(after);
      }
    });

    return favoriteState.when(
      data: (isFavorite) => IconButton(
        tooltip: isFavorite ? l10n.removeFromFavorites : l10n.addToFavorites,
        icon: ScaleTransition(
          scale: _scale,
          child: Icon(
            isFavorite ? Icons.favorite : Icons.favorite_border,
            color: isFavorite ? Colors.red : null,
          ),
        ),
        onPressed: () async {
          try {
            await ref.read(toggleFavoriteProvider)(pokemonId);
          } catch (error) {
            if (!context.mounted) return;

            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l10n.favoriteUpdateError)));
          }
        },
      ),
      loading: () =>
          const IconButton(onPressed: null, icon: Icon(Icons.favorite_border)),
      error: (error, stackTrace) => IconButton(
        tooltip: l10n.favoriteLoadError,
        onPressed: null,
        icon: const Icon(Icons.error_outline),
      ),
    );
  }
}
