import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pokedex_flutter/core/images/pokemon_image_cache_providers.dart';

final shareCardArtworkProvider = FutureProvider.autoDispose
    .family<Uint8List, String>((ref, url) async {
      if (url.isEmpty) throw StateError('Artwork unavailable');
      final manager = ref.watch(pokemonImageCacheManagerProvider);
      final file = await manager.getSingleFile(url);
      return file.readAsBytes();
    });
