import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pokedex_flutter/core/images/pokemon_image_cache_providers.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';

class TriviaPokemonArtwork extends ConsumerStatefulWidget {
  const TriviaPokemonArtwork({
    super.key,
    required this.url,
    required this.revealed,
    required this.onReady,
    required this.onFailed,
  });
  final String url;
  final bool revealed;
  final VoidCallback onReady, onFailed;
  @override
  ConsumerState<TriviaPokemonArtwork> createState() => _ArtworkState();
}

class _ArtworkState extends ConsumerState<TriviaPokemonArtwork> {
  bool _reported = false;
  void _report(bool success) {
    if (_reported) return;
    _reported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (success) {
        widget.onReady();
      } else {
        widget.onFailed();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return SizedBox(
      height: 180,
      child: CachedNetworkImage(
        imageUrl: widget.url,
        cacheManager: ref.watch(pokemonImageCacheManagerProvider),
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
        placeholder: (_, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              Text(l.triviaImageLoading),
            ],
          ),
        ),
        errorWidget: (_, _, _) {
          _report(false);
          return Center(child: Text(l.triviaImageError));
        },
        imageBuilder: (context, provider) {
          _report(true);
          return Center(
            child: ColoredBox(
              color: Colors.white,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: widget.revealed ? 0.0 : 1.0),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                builder: (context, opacity, child) => ColorFiltered(
                  colorFilter: ColorFilter.mode(
                    Colors.black.withValues(alpha: opacity),
                    BlendMode.srcATop,
                  ),
                  child: child!,
                ),
                child: Image(
                  image: provider,
                  fit: BoxFit.contain,
                  semanticLabel: l.triviaSilhouette,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
