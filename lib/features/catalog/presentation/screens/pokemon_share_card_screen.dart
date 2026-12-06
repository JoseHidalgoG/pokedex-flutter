import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pokedex_flutter/core/share/capture_png.dart';
import 'package:pokedex_flutter/core/share/share_image_provider.dart';
import 'package:pokedex_flutter/features/catalog/domain/entities/pokemon_detail.dart';
import 'package:pokedex_flutter/features/catalog/presentation/providers/share_card_artwork_provider.dart';
import 'package:pokedex_flutter/features/catalog/presentation/widgets/share/pokemon_share_card.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';

class PokemonShareCardScreen extends ConsumerStatefulWidget {
  const PokemonShareCardScreen({super.key, required this.detail});
  final PokemonDetail detail;

  @override
  ConsumerState<PokemonShareCardScreen> createState() =>
      _PokemonShareCardScreenState();
}

class _PokemonShareCardScreenState
    extends ConsumerState<PokemonShareCardScreen> {
  final _boundary = GlobalKey();
  final _shareButton = GlobalKey();
  Uint8List? _readyBytes;
  bool _busy = false;

  void _report(Uint8List bytes, bool ready) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          ref
                  .read(
                    shareCardArtworkProvider(widget.detail.pokemon.imageUrl),
                  )
                  .value !=
              bytes) {
        return;
      }
      final next = ready ? bytes : null;
      if (_readyBytes != next) setState(() => _readyBytes = next);
    });
  }

  Future<void> _capture() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final png = await capturePng(_boundary);
      if (!mounted) return;
      final box = _shareButton.currentContext?.findRenderObject();
      final origin = box is RenderBox && box.hasSize
          ? box.localToGlobal(Offset.zero) & box.size
          : null;
      await ref.read(shareImageProvider)(
        png,
        filename: 'pokemon-${widget.detail.pokemon.id}.png',
        origin: origin,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.shareCardCaptureError),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final provider = shareCardArtworkProvider(widget.detail.pokemon.imageUrl);
    final state = ref.watch(provider);
    final bytes = state.value;
    final ready =
        !state.isLoading &&
        !state.hasError &&
        bytes != null &&
        identical(bytes, _readyBytes);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.shareCardTitle)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: RepaintBoundary(
                    key: _boundary,
                    child: PokemonShareCard(
                      detail: widget.detail,
                      artwork: state.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (_, _) =>
                            const Icon(Icons.broken_image_outlined),
                        data: (bytes) => Image.memory(
                          bytes,
                          fit: BoxFit.contain,
                          semanticLabel: l10n.pokemonArtworkLabel(
                            widget.detail.pokemon.name,
                          ),
                          frameBuilder: (context, child, frame, synchronous) {
                            if (frame != null || synchronous) {
                              _report(bytes, true);
                            }
                            return child;
                          },
                          errorBuilder: (context, error, stack) {
                            _report(bytes, false);
                            return const Icon(Icons.broken_image_outlined);
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (!ready && !state.isLoading)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  l10n.shareCardArtworkPending,
                  textAlign: TextAlign.center,
                ),
              ),
            if (!ready && !state.isLoading)
              TextButton(
                onPressed: _busy
                    ? null
                    : () {
                        setState(() => _readyBytes = null);
                        ref.invalidate(provider);
                      },
                child: Text(l10n.retry),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                key: _shareButton,
                onPressed: ready && !_busy ? _capture : null,
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.share_outlined),
                label: Text(l10n.shareCardShare),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
