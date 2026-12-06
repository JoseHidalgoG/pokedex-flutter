import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pokedex_flutter/features/connectivity/connectivity_providers.dart';
import 'package:pokedex_flutter/features/connectivity/domain/connectivity_status.dart';

import 'package:pokedex_flutter/core/sync/domain/sync_failure.dart';
import 'package:pokedex_flutter/core/sync/domain/sync_status.dart';
import 'package:pokedex_flutter/features/catalog/presentation/providers/catalog_providers.dart';
import 'package:pokedex_flutter/l10n/generated/app_localizations.dart';

class ConnectivityBanner extends ConsumerWidget {
  const ConnectivityBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final connectivityAsync = ref.watch(connectivityStatusProvider);
    final syncAsync = ref.watch(catalogSyncStatusProvider);
    final lastSyncAsync = ref.watch(lastCatalogSyncProvider);

    final lastSyncAt = lastSyncAsync.asData?.value;

    final lastSyncText = lastSyncAt == null
        ? l10n.bannerNoPreviousSync
        : l10n.bannerLastSync(_formatDateTime(lastSyncAt));

    return connectivityAsync.when(
      data: (connectivityStatus) {
        final syncStatus = syncAsync.asData?.value;
        final isSyncing = syncStatus is SyncFullPassInProgress;

        late final String title;
        late String subtitle;
        late final IconData icon;
        late final Color color;
        late final Color backgroundColor;

        if (isSyncing) {
          title = l10n.bannerSyncing;
          subtitle = connectivityStatus == ConnectivityStatus.online
              ? l10n.bannerContinueBrowsing
              : l10n.bannerUpdatingLocal;

          icon = Icons.sync;
          color = colorScheme.onPrimaryContainer;
          backgroundColor = colorScheme.primaryContainer;
        } else {
          switch (connectivityStatus) {
            case ConnectivityStatus.online:
              title = l10n.bannerOnline;
              subtitle = l10n.bannerOnlineDetails(lastSyncText);
              icon = Icons.cloud_done;
              color = colorScheme.onTertiaryContainer;
              backgroundColor = colorScheme.tertiaryContainer;

            case ConnectivityStatus.offline:
              title = l10n.bannerOffline;
              subtitle = l10n.bannerOfflineDetails(lastSyncText);
              icon = Icons.cloud_off;
              color = colorScheme.onSurfaceVariant;
              backgroundColor = colorScheme.surfaceContainerHighest;

            case ConnectivityStatus.serviceUnavailable:
              title = l10n.bannerServiceUnavailable;
              subtitle = l10n.bannerServiceUnavailableDetails(lastSyncText);
              icon = Icons.warning_amber_rounded;
              color = colorScheme.onErrorContainer;
              backgroundColor = colorScheme.errorContainer;
          }

          if (syncStatus is SyncFailed) {
            subtitle = syncStatus.failure is NoConnection
                ? l10n.bannerSyncFailedOffline
                : l10n.bannerSyncFailedLocal;
          }
        }

        return Semantics(
          liveRegion: true,
          label: '$title. $subtitle',
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colorScheme.outlineVariant, width: 1),
              boxShadow: [
                BoxShadow(
                  color: colorScheme.shadow.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.appTitle,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                ),

                const SizedBox(height: 8),

                AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: backgroundColor,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(icon, color: color, size: 17),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                color: color,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              subtitle,
                              style: TextStyle(
                                color: color,
                                fontSize: 10,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                if (isSyncing) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      minHeight: 4,
                      backgroundColor: colorScheme.primaryContainer,
                      color: colorScheme.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (error, stackTrace) => const SizedBox.shrink(),
    );
  }
}

String _formatDateTime(DateTime dateTime) {
  final local = dateTime.toLocal();

  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');

  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');

  return '$day/$month · $hour:$minute';
}
