import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'offline_providers.dart';

class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(offlineStoreProvider);

    return ValueListenableBuilder<bool>(
      valueListenable: store.isOffline,
      builder: (context, offline, _) {
        return ValueListenableBuilder<int>(
          valueListenable: store.pendingChanges,
          builder: (context, pending, _) {
            if (!offline && pending == 0) {
              return child;
            }

            final theme = Theme.of(context);
            final colorScheme = theme.colorScheme;
            final background = offline
                ? colorScheme.errorContainer
                : colorScheme.secondaryContainer;
            final foreground = offline
                ? colorScheme.onErrorContainer
                : colorScheme.onSecondaryContainer;

            final parts = <String>[
              if (offline) 'Нет сети. Показаны сохранённые данные.',
              if (pending > 0)
                'Изменений в очереди: $pending.',
            ];

            return Column(
              children: [
                Material(
                  color: background,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
                      child: Row(
                        children: [
                          Icon(
                            offline ? Icons.cloud_off : Icons.cloud_upload,
                            size: 18,
                            color: foreground,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              parts.join(' '),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: foreground,
                              ),
                            ),
                          ),
                          if (offline)
                            TextButton(
                              onPressed: () {
                                ref
                                    .read(offlineControllerProvider)
                                    .syncNow();
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: foreground,
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text('Повторить'),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: child,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
