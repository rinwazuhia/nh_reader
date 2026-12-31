import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/app_update.dart';
import '../../data/models/local_models.dart';
import '../../data/services/offline_download_service.dart';
import '../../providers/core_providers.dart';
import '../../providers/gallery_providers.dart';
import '../../providers/update_providers.dart';
import '../widgets/update_dialog.dart';
import 'offline_folder_picker_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _pickOfflineFolder(BuildContext context, WidgetRef ref) async {
    final service = ref.read(offlineDownloadServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final granted = await service.ensureStoragePermission();
      if (!granted) {
        if (context.mounted) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Storage permission is required to choose an offline folder',
              ),
            ),
          );
        }
        return;
      }
      final String? picked;
      if (service.hasCustomPickDirectoryProvider) {
        picked = await service.pickOfflineDirectory();
      } else {
        final rootPath = await service.getInternalStorageRootPath();
        final currentActive = (await service.getPublicOfflineRoot()).path;
        if (!context.mounted) return;
        picked = await Navigator.of(context).push<String?>(
          MaterialPageRoute(
            builder: (_) => OfflineFolderPickerScreen(
              rootPath: rootPath,
              initialPath: currentActive,
              onOpenSystemPicker: () => service.pickOfflineDirectory(),
            ),
          ),
        );
      }
      if (picked == null || picked.trim().isEmpty) return;

      final current = ref.read(settingsProvider);
      await ref
          .read(settingsProvider.notifier)
          .update(current.copyWith(customOfflineDir: picked.trim()));
      if (!context.mounted) return;
      await _promptMoveExistingIfNeeded(
        context,
        ref,
        OfflineDownloadService.formatDisplayPath(picked),
      );
    } catch (e) {
      if (context.mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Could not change folder: $e')),
        );
      }
    }
  }

  Future<void> _resetOfflineFolder(BuildContext context, WidgetRef ref) async {
    final current = ref.read(settingsProvider);
    await ref
        .read(settingsProvider.notifier)
        .update(current.copyWith(customOfflineDir: ''));
    if (!context.mounted) return;
    await _promptMoveExistingIfNeeded(
      context,
      ref,
      OfflineDownloadService.publicFolderDisplayPath,
    );
  }

  Future<void> _promptMoveExistingIfNeeded(
    BuildContext context,
    WidgetRef ref,
    String targetLabel,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final items = ref.read(offlineDownloadsProvider).items;
    if (items.isEmpty) {
      messenger.showSnackBar(
        SnackBar(content: Text('Offline folder set to $targetLabel')),
      );
      return;
    }
    final targetRoot =
        await ref.read(offlineDownloadServiceProvider).getPublicOfflineRoot();
    final movableCount = items
        .where(
          (g) => !OfflineDownloadService.isInsideDirectory(
            g.coverPath,
            targetRoot.path,
          ),
        )
        .length;

    if (!context.mounted) return;
    if (movableCount == 0) {
      messenger.showSnackBar(
        SnackBar(content: Text('Offline folder set to $targetLabel')),
      );
      return;
    }

    final shouldMove = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Move existing downloads?'),
        content: Text(
          '$movableCount existing offline ${movableCount == 1 ? 'gallery is' : 'galleries are'} in a different folder. Move ${movableCount == 1 ? 'it' : 'them'} to $targetLabel now?',
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  key: const Key('move_dialog_move_now'),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text(
                    'Move now',
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key('move_dialog_only_new'),
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text(
                    'Only new downloads',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (!context.mounted) return;
    if (shouldMove == true) {
      try {
        final moved = await ref
            .read(offlineDownloadsProvider.notifier)
            .migrateAllDownloadsToCurrentRoot(
              onMigratedCover: (id, path) => ref
                  .read(readingHistoryProvider.notifier)
                  .updateLocalCoverPath(id, path),
            );
        if (context.mounted) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                'Moved $moved offline ${moved == 1 ? 'gallery' : 'galleries'} to $targetLabel',
              ),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          messenger.showSnackBar(
            SnackBar(content: Text('Move failed: $e')),
          );
        }
      }
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text('New downloads will be saved to $targetLabel')),
      );
    }
  }

  Future<void> _checkForUpdates(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(appUpdateProvider.notifier).checkForUpdate(manual: true);
    if (!context.mounted) return;
    final next = ref.read(appUpdateProvider);
    if (next.status == AppUpdateStatus.available) {
      await UpdateDialog.show(context);
    } else if (next.status == AppUpdateStatus.upToDate) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('You are on the latest version (v${next.currentVersion})'),
        ),
      );
      ref.read(appUpdateProvider.notifier).dismissDialog();
    } else if (next.status == AppUpdateStatus.error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            next.errorMessage ?? 'Failed to check for updates',
          ),
        ),
      );
      ref.read(appUpdateProvider.notifier).dismissDialog();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final cdn = ref.watch(cdnManagerProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final updateState = ref.watch(appUpdateProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionHeader('Appearance'),
          ListTile(
            title: const Text('Theme'),
            subtitle: Text(settings.themeOption.name.toUpperCase()),
            trailing: DropdownButton<AppThemeOption>(
              value: settings.themeOption,
              underline: const SizedBox.shrink(),
              items: AppThemeOption.values
                  .map(
                    (t) => DropdownMenuItem(
                      value: t,
                      child: Text(t.name.toUpperCase()),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) notifier.update(settings.copyWith(themeOption: v));
              },
            ),
          ),
          ListTile(
            title: const Text('Blacklisted Galleries'),
            subtitle: Text(
              settings.blacklistedBehavior == BlacklistedBehavior.blur
                  ? 'Blur thumbnail'
                  : 'Hide completely',
            ),
            trailing: DropdownButton<BlacklistedBehavior>(
              value: settings.blacklistedBehavior,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(
                  value: BlacklistedBehavior.blur,
                  child: Text('Blur'),
                ),
                DropdownMenuItem(
                  value: BlacklistedBehavior.hide,
                  child: Text('Hide'),
                ),
              ],
              onChanged: (v) {
                if (v != null) {
                  notifier.update(settings.copyWith(blacklistedBehavior: v));
                }
              },
            ),
          ),
          ListTile(
            key: const Key('settings_preferred_title_tile'),
            title: const Text('Gallery Title Language'),
            subtitle: Text(
              settings.preferredTitle == PreferredTitle.japanese
                  ? 'Japanese (fallback to English)'
                  : 'English',
            ),
            trailing: DropdownButton<PreferredTitle>(
              key: const Key('settings_preferred_title_dropdown'),
              value: settings.preferredTitle,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(
                  value: PreferredTitle.english,
                  child: Text('English'),
                ),
                DropdownMenuItem(
                  value: PreferredTitle.japanese,
                  child: Text('Japanese'),
                ),
              ],
              onChanged: (v) {
                if (v != null) {
                  notifier.update(settings.copyWith(preferredTitle: v));
                }
              },
            ),
          ),
          const Divider(),
          const _SectionHeader('Reader & CDN'),
          ListTile(
            title: const Text('Default Reader Mode'),
            trailing: DropdownButton<ReaderMode>(
              value: settings.readerMode,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(value: ReaderMode.ltr, child: Text('LTR')),
                DropdownMenuItem(value: ReaderMode.rtl, child: Text('RTL')),
                DropdownMenuItem(
                    value: ReaderMode.vertical, child: Text('Vertical')),
              ],
              onChanged: (v) {
                if (v != null) notifier.update(settings.copyWith(readerMode: v));
              },
            ),
          ),
          ListTile(
            title: const Text('Image CDN Mirror'),
            trailing: DropdownButton<int>(
              value: settings.preferredImageServerIndex
                  .clamp(0, cdn.imageServers.length - 1),
              underline: const SizedBox.shrink(),
              items: List.generate(
                cdn.imageServers.length,
                (i) => DropdownMenuItem(
                  value: i,
                  child: Text(Uri.parse(cdn.imageServers[i]).host),
                ),
              ),
              onChanged: (v) {
                if (v != null) {
                  notifier.update(
                      settings.copyWith(preferredImageServerIndex: v));
                }
              },
            ),
          ),
          ListTile(
            title: const Text('Thumbnail CDN Mirror'),
            trailing: DropdownButton<int>(
              value: settings.preferredThumbServerIndex
                  .clamp(0, cdn.thumbServers.length - 1),
              underline: const SizedBox.shrink(),
              items: List.generate(
                cdn.thumbServers.length,
                (i) => DropdownMenuItem(
                  value: i,
                  child: Text(Uri.parse(cdn.thumbServers[i]).host),
                ),
              ),
              onChanged: (v) {
                if (v != null) {
                  notifier.update(
                      settings.copyWith(preferredThumbServerIndex: v));
                }
              },
            ),
          ),
          const Divider(),
          const _SectionHeader('Offline Storage'),
          ListTile(
            key: const Key('settings_offline_folder_tile'),
            leading: const Icon(Icons.folder_outlined),
            title: const Text('Offline Download Folder'),
            subtitle: Text(
              OfflineDownloadService.formatDisplayPath(
                settings.customOfflineDir,
              ),
            ),
            trailing: settings.customOfflineDir.isNotEmpty
                ? IconButton(
                    key: const Key('settings_offline_folder_reset'),
                    icon: const Icon(Icons.restore),
                    tooltip:
                        'Reset to default (${OfflineDownloadService.publicFolderDisplayPath})',
                    onPressed: () => _resetOfflineFolder(context, ref),
                  )
                : const Icon(Icons.chevron_right),
            onTap: () => _pickOfflineFolder(context, ref),
          ),
          const Divider(),
          const _SectionHeader('Cache & Data'),
          ListTile(
            leading: const Icon(Icons.cleaning_services_outlined),
            title: const Text('Clear Image Cache'),
            onTap: () async {
              PaintingBinding.instance.imageCache.clear();
              await CachedNetworkImage.evictFromCache('');
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Image cache cleared')),
                );
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.history_toggle_off),
            title: const Text('Clear Search History'),
            onTap: () async {
              await ref.read(localStorageProvider).clearSearchHistory();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Search history cleared')),
                );
              }
            },
          ),
          const Divider(),
          const _SectionHeader('App Updates'),
          ListTile(
            key: const Key('settings_check_updates_tile'),
            leading: const Icon(Icons.system_update_outlined),
            title: const Text('Check for Updates'),
            subtitle: Text(
              'Current version: v${updateState.currentVersion} (${updateState.currentVersionCode})',
            ),
            trailing: updateState.status == AppUpdateStatus.checking
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right),
            onTap: updateState.status == AppUpdateStatus.checking
                ? null
                : () => _checkForUpdates(context, ref),
          ),
          SwitchListTile(
            key: const Key('settings_auto_check_updates_switch'),
            secondary: const Icon(Icons.autorenew),
            title: const Text('Auto-check updates on startup'),
            subtitle: const Text('Checks GitHub Releases every 6 hours'),
            value: settings.autoCheckUpdates,
            onChanged: (v) =>
                notifier.update(settings.copyWith(autoCheckUpdates: v)),
          ),
          const Divider(),
          const _SectionHeader('API Info'),
          const ListTile(
            leading: Icon(Icons.api),
            title: Text('nhentai REST API v2'),
            subtitle: Text('Powered by nhentai REST API v2 (OpenAPI 3.1.0)'),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
