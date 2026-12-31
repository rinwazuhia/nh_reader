import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/core/storage/local_storage.dart';
import 'package:nh_reader/data/models/app_update.dart';
import 'package:nh_reader/data/services/app_update_service.dart';
import 'package:nh_reader/presentation/screens/settings_screen.dart';
import 'package:nh_reader/presentation/widgets/update_dialog.dart';
import 'package:nh_reader/providers/core_providers.dart';
import 'package:nh_reader/providers/update_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PresetUpdateNotifier extends AppUpdateNotifier {
  _PresetUpdateNotifier(
    AppUpdateState initial, {
    required super.service,
    required super.storage,
  }) : super(autoCheckEnabled: () => true) {
    state = initial;
  }

  @override
  Future<void> loadCurrentVersion() async {}
}

AppUpdateInfo _sampleInfo() => const AppUpdateInfo(
      currentVersion: AppVersion(major: 1, minor: 0, patch: 0, raw: '1.0.0'),
      latestVersion: AppVersion(major: 1, minor: 1, patch: 0, raw: '1.1.0'),
      tagName: 'v1.1.0',
      releaseName: 'NH Reader v1.1.0',
      changelog: '- Added in-app updater\n- Improved Community Hub',
      htmlUrl: 'https://github.com/rinwazuhia/nh_reader/releases/tag/v1.1.0',
      asset: ReleaseAsset(
        name: 'nh_reader-v1.1.0-arm64-release.apk',
        downloadUrl: 'https://example.com/v1.1.0.apk',
        sizeBytes: 20 * 1024 * 1024,
      ),
    );

void main() {
  Future<void> pumpDialog(
    WidgetTester tester,
    AppUpdateState initialState,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorage(prefs);
    final service = AppUpdateService(httpClient: Dio(), isAndroidOverride: true);

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appUpdateProvider.overrideWith(
            (_) => _PresetUpdateNotifier(
              initialState,
              service: service,
              storage: storage,
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: UpdateDialog()),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('UpdateDialog renders available, downloading, permissionRequired, and error states',
      (tester) async {
    final info = _sampleInfo();

    await pumpDialog(
      tester,
      AppUpdateState(status: AppUpdateStatus.available, updateInfo: info),
    );
    expect(find.text('Update Available'), findsOneWidget);
    expect(find.text('v1.0.0 → v1.1.0'), findsOneWidget);
    expect(find.textContaining('Added in-app updater'), findsOneWidget);
    expect(find.byKey(const Key('update_now_button')), findsOneWidget);
    expect(find.byKey(const Key('update_skip_button')), findsOneWidget);

    await pumpDialog(
      tester,
      AppUpdateState(
        status: AppUpdateStatus.downloading,
        updateInfo: info,
        receivedBytes: 10 * 1024 * 1024,
        totalBytes: 20 * 1024 * 1024,
      ),
    );
    expect(find.text('Downloading update… 50%'), findsOneWidget);
    expect(find.byKey(const Key('update_cancel_button')), findsOneWidget);

    await pumpDialog(
      tester,
      AppUpdateState(
        status: AppUpdateStatus.permissionRequired,
        updateInfo: info,
        downloadedFilePath: '/tmp/app.apk',
      ),
    );
    expect(find.text('Install Permission Needed'), findsOneWidget);
    expect(find.byKey(const Key('update_open_settings_button')), findsOneWidget);
    expect(find.byKey(const Key('update_install_now_button')), findsOneWidget);

    await pumpDialog(
      tester,
      AppUpdateState(
        status: AppUpdateStatus.error,
        updateInfo: info,
        errorMessage: 'Network timeout',
      ),
    );
    expect(find.text('Update Failed'), findsOneWidget);
    expect(find.text('Network timeout'), findsOneWidget);
    expect(find.byKey(const Key('update_retry_button')), findsOneWidget);
  });

  testWidgets('SettingsScreen toggles autoCheckUpdates and shows App Updates section',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final scroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('settings_auto_check_updates_switch')),
      250,
      scrollable: scroll,
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('settings_check_updates_tile')),
      findsOneWidget,
    );
    expect(find.text('Current version: v1.0.0 (1)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('settings_auto_check_updates_switch')));
    await tester.pumpAndSettle();

    final saved = jsonDecode(prefs.getString('nh_app_settings')!)
        as Map<String, dynamic>;
    expect(saved['autoCheckUpdates'], isFalse);
  });
}
