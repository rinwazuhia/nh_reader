import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/core/storage/local_storage.dart';
import 'package:nh_reader/data/models/app_update.dart';
import 'package:nh_reader/data/services/app_update_service.dart';
import 'package:nh_reader/providers/update_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  _MockAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  group('AppVersion parsing & comparison', () {
    test('parses semver tags and compares segments numerically', () {
      final v102 = AppVersion.tryParse('v1.0.2')!;
      final v1010 = AppVersion.tryParse('V1.0.10+12')!;
      final v11 = AppVersion.tryParse('1.1')!;
      expect(v1010.isNewerThan(v102), isTrue);
      expect(v11.isNewerThan(v1010), isTrue);
      expect(v102.isNewerThan(v102), isFalse);
      expect(AppVersion.tryParse('nightly'), isNull);
      expect(AppVersion.tryParse(''), isNull);
    });
  });

  group('AppUpdateService.selectBestApkAsset', () {
    const arm64Named = ReleaseAsset(
      name: 'nh_reader-v1.0.1-arm64-release.apk',
      downloadUrl: 'https://example.com/arm64.apk',
      sizeBytes: 100,
    );
    const arm64Split = ReleaseAsset(
      name: 'app-arm64-v8a-release.apk',
      downloadUrl: 'https://example.com/arm64v8a.apk',
      sizeBytes: 100,
    );
    const armv7Split = ReleaseAsset(
      name: 'app-armeabi-v7a-release.apk',
      downloadUrl: 'https://example.com/armv7.apk',
      sizeBytes: 90,
    );
    const universal = ReleaseAsset(
      name: 'nh_reader-v1.0.1-universal.apk',
      downloadUrl: 'https://example.com/universal.apk',
      sizeBytes: 200,
    );
    const checksum = ReleaseAsset(
      name: 'SHA256SUMS.txt',
      downloadUrl: 'https://example.com/sums.txt',
      sizeBytes: 10,
    );

    test('matches ABI aliases and falls back to universal APK', () {
      expect(
        AppUpdateService.selectBestApkAsset(
          [checksum, armv7Split, arm64Named, universal],
          const ['arm64-v8a'],
        )?.name,
        arm64Named.name,
      );
      expect(
        AppUpdateService.selectBestApkAsset(
          [arm64Split, armv7Split],
          const ['arm64-v8a'],
        )?.name,
        arm64Split.name,
      );
      expect(
        AppUpdateService.selectBestApkAsset(
          [arm64Split, armv7Split, universal],
          const ['armeabi-v7a'],
        )?.name,
        armv7Split.name,
      );
      expect(
        AppUpdateService.selectBestApkAsset(
          [arm64Split, universal],
          const ['riscv64'],
        )?.name,
        universal.name,
      );
      expect(
        AppUpdateService.selectBestApkAsset([checksum], const ['arm64-v8a']),
        isNull,
      );
    });
  });

  group('AppUpdateService network & download', () {
    test('checkForUpdate ignores draft/prerelease and sends no Authorization header',
        () async {
      RequestOptions? captured;
      var payload = <String, dynamic>{
        'tag_name': 'v1.0.2',
        'name': 'NH Reader v1.0.2',
        'body': '- Bug fixes',
        'html_url': 'https://github.com/rinwazuhia/nh_reader/releases/tag/v1.0.2',
        'draft': false,
        'prerelease': false,
        'assets': [
          {
            'name': 'nh_reader-v1.0.2-arm64-release.apk',
            'browser_download_url': 'https://example.com/v1.0.2.apk',
            'size': 12345,
          },
        ],
      };

      final dio = Dio();
      dio.httpClientAdapter = _MockAdapter((options) async {
        captured = options;
        return ResponseBody.fromString(
          jsonEncode(payload),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = AppUpdateService(
        httpClient: dio,
        isAndroidOverride: true,
        versionInfoProvider: () async => const AppPlatformInfo(
          versionName: '1.0.0',
          versionCode: 1,
          supportedAbis: ['arm64-v8a'],
        ),
      );

      final info = await service.checkForUpdate();
      expect(info, isNotNull);
      expect(info!.latestVersion.normalized, '1.0.2');
      expect(info.asset?.name, 'nh_reader-v1.0.2-arm64-release.apk');
      expect(captured?.headers.containsKey('Authorization'), isFalse);
      expect(captured?.headers.containsKey('authorization'), isFalse);

      // Prerelease should be ignored.
      payload = {...payload, 'prerelease': true};
      expect(await service.checkForUpdate(), isNull);
    });

    test('downloadUpdate writes .part, validates size, renames to .apk, and cleans stale files',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('nh_update_test_');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      final updatesDir = Directory('${tempDir.path}/updates')..createSync();
      final staleFile = File('${updatesDir.path}/old.apk')
        ..writeAsStringSync('stale');

      final contentBytes = utf8.encode('APKDATA1234');
      final dio = Dio();
      dio.httpClientAdapter = _MockAdapter((_) async {
        return ResponseBody.fromBytes(contentBytes, 200);
      });

      final service = AppUpdateService(
        httpClient: dio,
        cacheDirProvider: () async => tempDir,
        isAndroidOverride: true,
      );

      final finalPath = await service.downloadUpdate(
        ReleaseAsset(
          name: 'test-release.apk',
          downloadUrl: 'https://example.com/test.apk',
          sizeBytes: contentBytes.length,
        ),
      );
      expect(staleFile.existsSync(), isFalse);
      expect(File(finalPath).existsSync(), isTrue);
      expect(File('$finalPath.part').existsSync(), isFalse);

      // Size mismatch removes .part and throws.
      await expectLater(
        () => service.downloadUpdate(
          const ReleaseAsset(
            name: 'bad-size.apk',
            downloadUrl: 'https://example.com/bad.apk',
            sizeBytes: 99999,
          ),
        ),
        throwsA(isA<Exception>()),
      );
      expect(File('${updatesDir.path}/bad-size.apk.part').existsSync(), isFalse);
    });
  });

  group('AppUpdateNotifier cooldown, skip, and install permission flow', () {
    test('respects 6h cooldown and skipped version on auto-check, bypasses on manual',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorage(prefs);
      var callCount = 0;
      var now = DateTime.utc(2026, 12, 31, 10, 0);

      final dio = Dio();
      dio.httpClientAdapter = _MockAdapter((_) async {
        callCount++;
        return ResponseBody.fromString(
          jsonEncode({
            'tag_name': 'v1.1.0',
            'name': 'v1.1.0',
            'body': 'Release notes',
            'html_url': 'https://github.com/rinwazuhia/nh_reader/releases/tag/v1.1.0',
            'assets': [
              {
                'name': 'nh_reader-v1.1.0-arm64-release.apk',
                'browser_download_url': 'https://example.com/v1.1.0.apk',
                'size': 5,
              },
            ],
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = AppUpdateService(
        httpClient: dio,
        isAndroidOverride: true,
        versionInfoProvider: () async => const AppPlatformInfo(
          versionName: '1.0.0',
          versionCode: 1,
          supportedAbis: ['arm64-v8a'],
        ),
      );

      final notifier = AppUpdateNotifier(
        service: service,
        storage: storage,
        autoCheckEnabled: () => true,
        clock: () => now,
      );
      await notifier.checkForUpdate(manual: false);
      expect(callCount, 1);
      expect(notifier.state.status, AppUpdateStatus.available);

      // Skip v1.1.0.
      await notifier.skipCurrentUpdate();
      expect(storage.loadSkippedUpdateVersion(), '1.1.0');

      // Within 6h cooldown: auto-check does not call network.
      now = now.add(const Duration(hours: 2));
      await notifier.checkForUpdate(manual: false);
      expect(callCount, 1);

      // After 6h cooldown: auto-check calls network but suppresses skipped version.
      now = now.add(const Duration(hours: 5));
      await notifier.checkForUpdate(manual: false);
      expect(callCount, 2);
      expect(notifier.state.status, AppUpdateStatus.idle);

      // Manual check bypasses skipped version.
      await notifier.checkForUpdate(manual: true);
      expect(callCount, 3);
      expect(notifier.state.status, AppUpdateStatus.available);
    });

    test('permissionRequired keeps downloaded APK and installs without re-downloading',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorage(prefs);
      final tempDir = await Directory.systemTemp.createTemp('nh_upd_perm_');
      addTearDown(() async {
        if (tempDir.existsSync()) await tempDir.delete(recursive: true);
      });

      var canInstall = false;
      var downloadCalls = 0;
      String? installedPath;
      final apkBytes = utf8.encode('APK42');

      final dio = Dio();
      dio.httpClientAdapter = _MockAdapter((options) async {
        if (options.path.endsWith('.apk')) {
          downloadCalls++;
          return ResponseBody.fromBytes(apkBytes, 200);
        }
        return ResponseBody.fromString(
          jsonEncode({
            'tag_name': 'v1.2.0',
            'name': 'v1.2.0',
            'body': 'Notes',
            'assets': [
              {
                'name': 'nh_reader-v1.2.0-arm64-release.apk',
                'browser_download_url': 'https://example.com/v1.2.0.apk',
                'size': apkBytes.length,
              },
            ],
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = AppUpdateService(
        httpClient: dio,
        isAndroidOverride: true,
        cacheDirProvider: () async => tempDir,
        versionInfoProvider: () async => const AppPlatformInfo(
          versionName: '1.0.0',
          versionCode: 1,
          supportedAbis: ['arm64-v8a'],
        ),
        canInstallProvider: () async => canInstall,
        installApkProvider: (path) async {
          installedPath = path;
          return true;
        },
      );

      final notifier = AppUpdateNotifier(
        service: service,
        storage: storage,
        autoCheckEnabled: () => true,
      );

      await notifier.checkForUpdate(manual: true);
      await notifier.startDownloadAndInstall();
      expect(downloadCalls, 1);
      expect(notifier.state.status, AppUpdateStatus.permissionRequired);
      expect(notifier.state.downloadedFilePath, isNotNull);

      // User grants permission and retries install -> no re-download.
      canInstall = true;
      await notifier.installReadyApk();
      expect(downloadCalls, 1);
      expect(installedPath, notifier.state.downloadedFilePath);
      expect(notifier.state.status, AppUpdateStatus.readyToInstall);
    });
  });
}
