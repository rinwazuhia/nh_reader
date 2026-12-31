import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/update_constants.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/app_update.dart';
import '../../providers/update_providers.dart';

class UpdateDialog extends ConsumerWidget {
  const UpdateDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const UpdateDialog(),
    );
  }

  Future<void> _openReleasePage(String? url) async {
    final target = (url != null && url.isNotEmpty)
        ? url
        : UpdateConstants.releasesPageUrl;
    final uri = Uri.tryParse(target);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appUpdateProvider);
    final notifier = ref.read(appUpdateProvider.notifier);
    final info = state.updateInfo;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDownloading = state.status == AppUpdateStatus.downloading;
    final percent = (state.progress * 100).round();

    return PopScope(
      canPop: !isDownloading,
      child: AlertDialog(
        key: const Key('update_dialog'),
        title: Row(
          children: [
            Icon(Icons.system_update_outlined, color: scheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                state.status == AppUpdateStatus.permissionRequired
                    ? 'Install Permission Needed'
                    : state.status == AppUpdateStatus.error
                        ? 'Update Failed'
                        : 'Update Available',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (info != null) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: scheme.primary.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        'v${info.currentVersion.normalized} → v${info.latestVersion.normalized}',
                        key: const Key('update_dialog_version_badge'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    if ((info.asset?.sizeBytes ?? 0) > 0)
                      Text(
                        Formatters.formatBytes(info.asset!.sizeBytes),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (state.status == AppUpdateStatus.available ||
                    state.status == AppUpdateStatus.readyToInstall) ...[
                  Text(
                    info.releaseName,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 200),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SingleChildScrollView(
                      child: Text(
                        info.changelog.isNotEmpty
                            ? info.changelog
                            : 'See release notes on GitHub.',
                        style: theme.textTheme.bodySmall?.copyWith(height: 1.38),
                      ),
                    ),
                  ),
                ],
              ],
              if (isDownloading) ...[
                Text(
                  'Downloading update… $percent%',
                  key: const Key('update_dialog_progress_text'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  key: const Key('update_dialog_progress_bar'),
                  value: state.totalBytes > 0 ? state.progress : null,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 6),
                Text(
                  state.totalBytes > 0
                      ? '${Formatters.formatBytes(state.receivedBytes)} / ${Formatters.formatBytes(state.totalBytes)}'
                      : Formatters.formatBytes(state.receivedBytes),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (state.status == AppUpdateStatus.permissionRequired) ...[
                Text(
                  'To install the downloaded APK, please allow "Install unknown apps" for NH Reader in Settings, then return and tap Install Now.',
                  key: const Key('update_dialog_permission_text'),
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.38),
                ),
              ],
              if (state.status == AppUpdateStatus.readyToInstall) ...[
                const SizedBox(height: 10),
                Text(
                  'Update downloaded and ready to install.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.greenAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (state.status == AppUpdateStatus.error) ...[
                Text(
                  state.errorMessage ?? 'Unable to complete update.',
                  key: const Key('update_dialog_error_text'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.redAccent,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: _buildActions(context, state, notifier, info),
      ),
    );
  }

  List<Widget> _buildActions(
    BuildContext context,
    AppUpdateState state,
    AppUpdateNotifier notifier,
    AppUpdateInfo? info,
  ) {
    switch (state.status) {
      case AppUpdateStatus.downloading:
        return [
          TextButton(
            key: const Key('update_cancel_button'),
            onPressed: notifier.cancelDownload,
            child: const Text('Cancel'),
          ),
        ];

      case AppUpdateStatus.permissionRequired:
        return [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          OutlinedButton(
            key: const Key('update_open_settings_button'),
            onPressed: notifier.openUnknownSourcesSettings,
            child: const Text('Open Settings'),
          ),
          FilledButton(
            key: const Key('update_install_now_button'),
            onPressed: notifier.installReadyApk,
            child: const Text('Install Now'),
          ),
        ];

      case AppUpdateStatus.readyToInstall:
        return [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          FilledButton(
            key: const Key('update_install_now_button'),
            onPressed: notifier.installReadyApk,
            child: const Text('Install Now'),
          ),
        ];

      case AppUpdateStatus.error:
        return [
          TextButton(
            key: const Key('update_open_github_button'),
            onPressed: () => _openReleasePage(info?.htmlUrl),
            child: const Text('Open on GitHub'),
          ),
          TextButton(
            onPressed: () {
              notifier.dismissDialog();
              Navigator.pop(context);
            },
            child: const Text('Close'),
          ),
          if (info?.asset != null)
            FilledButton(
              key: const Key('update_retry_button'),
              onPressed: notifier.startDownloadAndInstall,
              child: const Text('Retry'),
            ),
        ];

      case AppUpdateStatus.available:
      default:
        return [
          TextButton(
            key: const Key('update_skip_button'),
            onPressed: () async {
              await notifier.skipCurrentUpdate();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Skip Version'),
          ),
          TextButton(
            key: const Key('update_open_github_button'),
            onPressed: () => _openReleasePage(info?.htmlUrl),
            child: const Text('GitHub'),
          ),
          TextButton(
            key: const Key('update_later_button'),
            onPressed: () => Navigator.pop(context),
            child: const Text('Later'),
          ),
          if (info?.asset != null)
            FilledButton(
              key: const Key('update_now_button'),
              onPressed: notifier.startDownloadAndInstall,
              child: const Text('Update Now'),
            ),
        ];
    }
  }
}
