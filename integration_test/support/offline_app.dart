import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:pokedex_flutter/core/database/app_database.dart';
import 'package:pokedex_flutter/core/database/app_database_provider.dart';
import 'package:pokedex_flutter/core/images/pokemon_image_cache.dart';
import 'package:pokedex_flutter/core/images/pokemon_image_cache_providers.dart';
import 'package:pokedex_flutter/core/network/pokeapi_graphql_client_provider.dart';
import 'package:pokedex_flutter/features/connectivity/connectivity_providers.dart';
import 'package:pokedex_flutter/features/connectivity/data/connectivity_service.dart';
import 'package:pokedex_flutter/features/navigation/presentation/screens/main_navigation_screen.dart';
import 'package:pokedex_flutter/main.dart';

import 'waiting.dart';

const _integrationDatabaseName = 'pokedex_integration';
const _integrationImageCacheKey = 'pokemonImagesIntegration';

AppDatabase _openIntegrationDatabase() {
  return AppDatabase(driftDatabase(name: _integrationDatabaseName));
}

Future<void> _emptyDatabase(AppDatabase database) {
  return database.transaction(() async {
    for (final table in database.allTables) {
      await database.delete(table).go();
    }
  });
}

class AirplaneModeConnectivity implements Connectivity {
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async {
    return const [ConnectivityResult.none];
  }

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged {
    return const Stream.empty();
  }
}

class RecordingOfflineClient extends http.BaseClient {
  final attemptedRequests = <String>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    attemptedRequests.add(_describedRequest(request));
    throw const SocketException('Sin red en la prueba de integración');
  }
}

String _describedRequest(http.BaseRequest request) {
  final graphQLOperation = switch (request) {
    http.Request(:final body) when body.startsWith('{') =>
      (jsonDecode(body) as Map<String, Object?>)['operationName'],
    _ => null,
  };
  return [request.method, request.url, ?graphQLOperation].join(' ');
}

Future<OfflineApp> withOfflineApp(
  WidgetTester tester, {
  required Future<void> Function(AppDatabase database) storedData,
  required Future<void> Function(OfflineApp app) use,
}) async {
  final app = OfflineApp._(tester);
  await app._start(storedData);
  try {
    await use(app);
  } finally {
    await app._stop();
  }
  return app;
}

class OfflineApp {
  OfflineApp._(this._tester);

  final WidgetTester _tester;
  final pokeApi = RecordingOfflineClient();
  final _imageDownloads = RecordingOfflineClient();

  AppDatabase? _database;
  PokemonImageCache? _imageCache;

  AppDatabase get database => _database!;

  Future<void> restart() async {
    await _stop();
    _database = _openIntegrationDatabase();
    await _launch();
  }

  Future<void> _start(
    Future<void> Function(AppDatabase database) storedData,
  ) async {
    _imageCache = PokemonImageCache(
      config: await _imageCacheInMemory(_imageDownloads),
    );
    final database = _openIntegrationDatabase();
    await _emptyDatabase(database);
    await storedData(database);
    _database = database;
    await _launch();
  }

  Future<void> _launch() async {
    await _tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appRepositoryOverrides,
          appDatabaseProvider.overrideWithValue(database),
          connectivityServiceProvider.overrideWith(
            (ref) => ConnectivityService(
              connectivity: AirplaneModeConnectivity(),
              graphQLClient: ref.watch(pokeApiGraphQLClientProvider),
            ),
          ),
          pokeApiHttpClientProvider.overrideWithValue(pokeApi),
          pokemonImageCacheProvider.overrideWithValue(_imageCache!),
        ],
        child: const MainApp(),
      ),
    );
    await _tester.pumpUntilFound(find.byType(MainNavigationScreen));
  }

  Future<void> _stop() async {
    final database = _database;
    if (database == null) {
      return;
    }
    await _tester.pumpWidget(const SizedBox.shrink());
    await _tester.pump(_settleAfterClosing);
    await _waitForPendingWrites(database);
    await database.close();
    _database = null;
  }
}

const _settleAfterClosing = Duration(milliseconds: 300);
const _pendingWritesPatience = Duration(seconds: 5);

Future<void> _waitForPendingWrites(AppDatabase database) async {
  await database
      .customSelect('SELECT 1')
      .get()
      .timeout(_pendingWritesPatience, onTimeout: () => const []);
}

Future<Config> _imageCacheInMemory(http.Client network) async {
  final fileSystem = MemoryCacheSystem();
  return Config(
    _integrationImageCacheKey,
    repo: JsonCacheInfoRepository.withFile(
      await fileSystem.createFile('$_integrationImageCacheKey.json'),
    ),
    fileSystem: fileSystem,
    fileService: HttpFileService(httpClient: network),
  );
}
