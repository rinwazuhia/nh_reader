import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/core/network/cdn_manager.dart';
import 'package:nh_reader/core/storage/local_storage.dart';
import 'package:nh_reader/data/models/local_models.dart';
import 'package:nh_reader/data/services/offline_download_service.dart';
import 'package:nh_reader/presentation/screens/library_screen.dart';
import 'package:nh_reader/presentation/screens/offline_folder_picker_screen.dart';
import 'package:nh_reader/presentation/screens/settings_screen.dart';
import 'package:nh_reader/providers/core_providers.dart';
import 'package:nh_reader/providers/gallery_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

const List<int> _kOneByOnePng = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
];

void main() {
  test('isLegacyInternalPath accurately detects internal vs public paths', () {
    expect(
      OfflineDownloadService.isLegacyInternalPath(
        '/data/user/0/com.nhreader.nh_reader/app_flutter/downloads/123/cover.webp',
      ),
      isTrue,
    );
    expect(
      OfflineDownloadService.isLegacyInternalPath(
        'C:\\Users\\test\\app_flutter\\downloads\\123\\cover.webp',
      ),
      isTrue,
    );
    expect(
      OfflineDownloadService.isLegacyInternalPath(
        '/storage/emulated/0/Download/NH Reader/123/cover.webp',
      ),
      isFalse,
    );
    expect(OfflineDownloadService.isLegacyInternalPath(''), isFalse);
  });

  test(
    'migrateLegacyGallery copies files to Download/NH Reader, creates .nomedia, and deletes legacy directory',
    () async {
      final tempDir = Directory.systemTemp.createTempSync('nh_migrate_test_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final legacyRoot =
          Directory('${tempDir.path}/app_flutter/downloads')..createSync(recursive: true);
      final legacyGalleryDir =
          Directory('${legacyRoot.path}/555')..createSync(recursive: true);
      final publicRoot = Directory('${tempDir.path}/Download/NH Reader');

      final oldCover = File('${legacyGalleryDir.path}/cover.png')
        ..writeAsBytesSync(_kOneByOnePng);
      final oldP1 = File('${legacyGalleryDir.path}/page_1.png')
        ..writeAsBytesSync(_kOneByOnePng);
      final oldP2 = File('${legacyGalleryDir.path}/page_2.png')
        ..writeAsBytesSync(_kOneByOnePng);

      final service = OfflineDownloadService(
        cdnManager: CdnManager(),
        publicRootProvider: () async => publicRoot,
        legacyRootProvider: () async => legacyRoot,
        ensurePermissionProvider: () async => true,
      );

      final legacy = OfflineGallery(
        id: 555,
        mediaId: '999',
        title: 'Legacy Gallery',
        thumbnail: 'galleries/999/thumb.webp',
        coverPath: oldCover.path,
        pagePaths: [oldP1.path, oldP2.path],
        totalBytes: oldCover.lengthSync() + oldP1.lengthSync() + oldP2.lengthSync(),
        downloadedAt: 1700000000,
      );

      final migrated = await service.migrateLegacyGallery(legacy);

      expect(File('${publicRoot.path}/.nomedia').existsSync(), isTrue);
      expect(File(migrated.coverPath).existsSync(), isTrue);
      expect(
        migrated.coverPath.replaceAll('\\', '/'),
        endsWith('/Download/NH Reader/555/cover.png'),
      );
      expect(migrated.pagePaths.length, 2);
      expect(File(migrated.pagePaths[0]).existsSync(), isTrue);
      expect(File(migrated.pagePaths[1]).existsSync(), isTrue);
      expect(legacyGalleryDir.existsSync(), isFalse);
    },
  );

  test(
    'deleteGalleryFiles removes gallery directories from both public and legacy roots',
    () async {
      final tempDir = Directory.systemTemp.createTempSync('nh_delete_test_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final legacyRoot = Directory('${tempDir.path}/app_flutter/downloads');
      final publicRoot = Directory('${tempDir.path}/Download/NH Reader');
      final legacyDir = Directory('${legacyRoot.path}/321')..createSync(recursive: true);
      final publicDir = Directory('${publicRoot.path}/321')..createSync(recursive: true);
      File('${legacyDir.path}/cover.png').writeAsBytesSync(_kOneByOnePng);
      File('${publicDir.path}/cover.png').writeAsBytesSync(_kOneByOnePng);

      final service = OfflineDownloadService(
        cdnManager: CdnManager(),
        publicRootProvider: () async => publicRoot,
        legacyRootProvider: () async => legacyRoot,
        ensurePermissionProvider: () async => true,
      );

      await service.deleteGalleryFiles(321);

      expect(legacyDir.existsSync(), isFalse);
      expect(publicDir.existsSync(), isFalse);
    },
  );

  test(
    'OfflineDownloadsNotifier.migrateLegacyDownloads updates storage, state, and reading history',
    () async {
      final tempDir = Directory.systemTemp.createTempSync('nh_notifier_migrate_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final legacyRoot =
          Directory('${tempDir.path}/app_flutter/downloads')..createSync(recursive: true);
      final legacyGalleryDir =
          Directory('${legacyRoot.path}/600')..createSync(recursive: true);
      final publicRoot = Directory('${tempDir.path}/Download/NH Reader');

      final oldCover = File('${legacyGalleryDir.path}/cover.png')
        ..writeAsBytesSync(_kOneByOnePng);
      final oldP1 = File('${legacyGalleryDir.path}/page_1.png')
        ..writeAsBytesSync(_kOneByOnePng);

      final initialOffline = OfflineGallery(
        id: 600,
        mediaId: '6000',
        title: 'Notifier Migrate Gallery',
        thumbnail: 'galleries/6000/thumb.webp',
        coverPath: oldCover.path,
        pagePaths: [oldP1.path],
        totalBytes: oldCover.lengthSync() + oldP1.lengthSync(),
        downloadedAt: 1700000000,
      );
      final initialHistory = ReadingHistoryItem(
        galleryId: 600,
        mediaId: '6000',
        title: 'Notifier Migrate Gallery',
        thumbnail: 'galleries/6000/thumb.webp',
        localCoverPath: oldCover.path,
        numPages: 1,
        lastPage: 1,
        readAt: 1700000100,
      );

      SharedPreferences.setMockInitialValues({
        'nh_offline_galleries': [jsonEncode(initialOffline.toJson())],
        'nh_reading_history': [jsonEncode(initialHistory.toJson())],
      });
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorage(prefs);
      final service = OfflineDownloadService(
        cdnManager: CdnManager(),
        publicRootProvider: () async => publicRoot,
        legacyRootProvider: () async => legacyRoot,
        ensurePermissionProvider: () async => true,
      );

      final offlineNotifier = OfflineDownloadsNotifier(storage, service);
      final historyNotifier = ReadingHistoryNotifier(storage);

      final moved = await offlineNotifier.migrateLegacyDownloads(
        onMigratedCover: historyNotifier.updateLocalCoverPath,
      );

      expect(moved, 1);
      final updatedOffline = offlineNotifier.state.find(600)!;
      expect(
        OfflineDownloadService.isLegacyInternalPath(updatedOffline.coverPath),
        isFalse,
      );
      expect(File(updatedOffline.coverPath).existsSync(), isTrue);
      expect(historyNotifier.state.first.localCoverPath, updatedOffline.coverPath);
      expect(storage.loadOfflineGalleries().first.coverPath, updatedOffline.coverPath);
    },
  );

  test(
    'migrateLegacyGallery throws and keeps legacy files when permission is denied',
    () async {
      final tempDir = Directory.systemTemp.createTempSync('nh_perm_denied_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final legacyRoot =
          Directory('${tempDir.path}/app_flutter/downloads')..createSync(recursive: true);
      final legacyGalleryDir =
          Directory('${legacyRoot.path}/700')..createSync(recursive: true);
      final publicRoot = Directory('${tempDir.path}/Download/NH Reader');
      final oldCover = File('${legacyGalleryDir.path}/cover.png')
        ..writeAsBytesSync(_kOneByOnePng);

      final service = OfflineDownloadService(
        cdnManager: CdnManager(),
        publicRootProvider: () async => publicRoot,
        legacyRootProvider: () async => legacyRoot,
        ensurePermissionProvider: () async => false,
      );

      final legacy = OfflineGallery(
        id: 700,
        mediaId: '7000',
        title: 'Permission Denied Gallery',
        coverPath: oldCover.path,
        pagePaths: [oldCover.path],
        totalBytes: oldCover.lengthSync(),
        downloadedAt: 1700000000,
      );

      await expectLater(
        service.migrateLegacyGallery(legacy),
        throwsA(
          predicate<Object>(
            (e) => e.toString().contains('Storage permission'),
          ),
        ),
      );
      expect(oldCover.existsSync(), isTrue);
      expect(publicRoot.existsSync(), isFalse);
    },
  );

  test('AppSettings customOfflineDir backward compatibility and round-trip', () {
    final legacy = AppSettings.fromJson({
      'themeOption': 'amoled',
      'readerMode': 'ltr',
    });
    expect(legacy.customOfflineDir, '');

    final updated = legacy.copyWith(
      customOfflineDir: '/storage/emulated/0/Documents/MyComics',
    );
    final roundTrip = AppSettings.fromJson(updated.toJson());
    expect(
      roundTrip.customOfflineDir,
      '/storage/emulated/0/Documents/MyComics',
    );
  });

  test('formatDisplayPath and isInsideDirectory handle internal and custom paths', () {
    expect(
      OfflineDownloadService.formatDisplayPath(''),
      'Download/NH Reader',
    );
    expect(
      OfflineDownloadService.formatDisplayPath(
        '/storage/emulated/0/Documents/Comics/',
      ),
      'Documents/Comics',
    );
    expect(
      OfflineDownloadService.formatDisplayPath('/storage/emulated/0'),
      'Internal Storage',
    );

    expect(
      OfflineDownloadService.isInsideDirectory(
        '/storage/emulated/0/Documents/Comics/123/cover.png',
        '/storage/emulated/0/Documents/Comics/',
      ),
      isTrue,
    );
    expect(
      OfflineDownloadService.isInsideDirectory(
        '/storage/emulated/0/Download/NH Reader/123/cover.png',
        '/storage/emulated/0/Documents/Comics',
      ),
      isFalse,
    );
  });

  test(
    'OfflineDownloadsNotifier.migrateAllDownloadsToCurrentRoot moves items between public and custom folders',
    () async {
      final tempDir = Directory.systemTemp.createTempSync('nh_custom_move_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final oldRoot = Directory('${tempDir.path}/Download/NH Reader');
      final newRoot = Directory('${tempDir.path}/Documents/MyComics');
      final oldGalleryDir = Directory('${oldRoot.path}/801')
        ..createSync(recursive: true);

      final oldCover = File('${oldGalleryDir.path}/cover.png')
        ..writeAsBytesSync(_kOneByOnePng);
      final oldPage = File('${oldGalleryDir.path}/page_1.png')
        ..writeAsBytesSync(_kOneByOnePng);

      final offlineItem = OfflineGallery(
        id: 801,
        mediaId: '8001',
        title: 'Custom Move Gallery',
        thumbnail: 'galleries/8001/thumb.webp',
        coverPath: oldCover.path,
        pagePaths: [oldPage.path],
        totalBytes: oldCover.lengthSync() + oldPage.lengthSync(),
        downloadedAt: 1700000000,
      );
      final historyItem = ReadingHistoryItem(
        galleryId: 801,
        mediaId: '8001',
        title: 'Custom Move Gallery',
        thumbnail: 'galleries/8001/thumb.webp',
        localCoverPath: oldCover.path,
        numPages: 1,
        lastPage: 1,
        readAt: 1700000100,
      );

      SharedPreferences.setMockInitialValues({
        'nh_offline_galleries': [jsonEncode(offlineItem.toJson())],
        'nh_reading_history': [jsonEncode(historyItem.toJson())],
      });
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorage(prefs);

      String activeDir = oldRoot.path;
      final service = OfflineDownloadService(
        cdnManager: CdnManager(),
        customOfflineDirProvider: () => activeDir,
        ensurePermissionProvider: () async => true,
      );

      final offlineNotifier = OfflineDownloadsNotifier(storage, service);
      final historyNotifier = ReadingHistoryNotifier(storage);

      // Switch target folder to Documents/MyComics and migrate.
      activeDir = newRoot.path;
      final moved = await offlineNotifier.migrateAllDownloadsToCurrentRoot(
        onMigratedCover: historyNotifier.updateLocalCoverPath,
      );

      expect(moved, 1);
      final updated = offlineNotifier.state.find(801)!;
      expect(
        OfflineDownloadService.isInsideDirectory(updated.coverPath, newRoot.path),
        isTrue,
      );
      expect(File('${newRoot.path}/.nomedia').existsSync(), isTrue);
      expect(File(updated.coverPath).existsSync(), isTrue);
      expect(File(updated.pagePaths.single).existsSync(), isTrue);
      expect(oldGalleryDir.existsSync(), isFalse);
      expect(historyNotifier.state.first.localCoverPath, updated.coverPath);
    },
  );

  testWidgets(
    'SettingsScreen shows default Download/NH Reader, allows picking custom folder, and resets to default',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final fakeService = OfflineDownloadService(
        cdnManager: CdnManager(),
        ensurePermissionProvider: () async => true,
        pickDirectoryProvider: () async => '/storage/emulated/0/Documents/Manga',
      );

      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            offlineDownloadServiceProvider.overrideWithValue(fakeService),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return const MaterialApp(
                home: SettingsScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('settings_offline_folder_tile')),
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();

      expect(find.text('Download/NH Reader'), findsOneWidget);
      expect(find.byKey(const Key('settings_offline_folder_reset')), findsNothing);

      await tester.tap(find.byKey(const Key('settings_offline_folder_tile')));
      await tester.pumpAndSettle();

      expect(
        container.read(settingsProvider).customOfflineDir,
        '/storage/emulated/0/Documents/Manga',
      );
      expect(find.text('Documents/Manga'), findsOneWidget);
      expect(
        find.byKey(const Key('settings_offline_folder_reset')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('settings_offline_folder_reset')));
      await tester.pumpAndSettle();

      expect(container.read(settingsProvider).customOfflineDir, '');
      expect(find.text('Download/NH Reader'), findsOneWidget);
      expect(find.byKey(const Key('settings_offline_folder_reset')), findsNothing);
    },
  );

  testWidgets(
    'OfflineFolderPickerScreen browses subfolders, creates a new subfolder, and returns chosen path',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('nh_picker_ui_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final downloadDir = Directory('${tempDir.path}/Download')
        ..createSync(recursive: true);
      final docsDir = Directory('${tempDir.path}/Documents')
        ..createSync(recursive: true);

      String? selectedPath;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    selectedPath = await Navigator.of(context).push<String?>(
                      MaterialPageRoute(
                        builder: (_) => OfflineFolderPickerScreen(
                          rootPath: tempDir.path,
                          initialPath: tempDir.path,
                        ),
                      ),
                    );
                  },
                  child: const Text('Open Picker'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Picker'));
      await tester.pumpAndSettle();

      expect(find.text('Download'), findsOneWidget);
      expect(find.text('Documents'), findsOneWidget);
      expect(downloadDir.existsSync(), isTrue);
      expect(docsDir.existsSync(), isTrue);

      await tester.tap(find.text('Documents'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('folder_picker_up')), findsOneWidget);

      await tester.tap(find.byKey(const Key('folder_picker_new_folder')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('folder_picker_new_name_field')),
        'MyManga',
      );
      await tester.tap(find.byKey(const Key('folder_picker_new_create_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('folder_picker_select')));
      await tester.pumpAndSettle();

      expect(selectedPath, isNotNull);
      expect(
        selectedPath!.replaceAll('\\', '/'),
        endsWith('/Documents/MyManga'),
      );
      expect(Directory(selectedPath!).existsSync(), isTrue);
    },
  );

  testWidgets(
    'SettingsScreen move existing downloads dialog renders full-width centered buttons',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('nh_dialog_btns_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final oldRoot = Directory('${tempDir.path}/Download/NH Reader');
      final newRoot = Directory('${tempDir.path}/Documents/Comics')
        ..createSync(recursive: true);
      final oldDir = Directory('${oldRoot.path}/901')
        ..createSync(recursive: true);
      final oldCover = File('${oldDir.path}/cover.png')
        ..writeAsBytesSync(_kOneByOnePng);

      final existingItem = OfflineGallery(
        id: 901,
        mediaId: '9001',
        title: 'Dialog Test Gallery',
        coverPath: oldCover.path,
        pagePaths: [oldCover.path],
        totalBytes: oldCover.lengthSync(),
        downloadedAt: 1700000000,
      );

      SharedPreferences.setMockInitialValues({
        'nh_offline_galleries': [jsonEncode(existingItem.toJson())],
      });
      final prefs = await SharedPreferences.getInstance();

      final fakeService = OfflineDownloadService(
        cdnManager: CdnManager(),
        ensurePermissionProvider: () async => true,
        pickDirectoryProvider: () async => newRoot.path,
        customOfflineDirProvider: () => newRoot.path,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            offlineDownloadServiceProvider.overrideWithValue(fakeService),
          ],
          child: const MaterialApp(
            home: SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('settings_offline_folder_tile')),
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('settings_offline_folder_tile')));
      await tester.pumpAndSettle();

      expect(find.text('Move existing downloads?'), findsOneWidget);
      final moveNowFinder = find.byKey(const Key('move_dialog_move_now'));
      final onlyNewFinder = find.byKey(const Key('move_dialog_only_new'));
      expect(moveNowFinder, findsOneWidget);
      expect(onlyNewFinder, findsOneWidget);

      final moveNowRect = tester.getRect(moveNowFinder);
      final onlyNewRect = tester.getRect(onlyNewFinder);
      expect(moveNowRect.width, closeTo(onlyNewRect.width, 1.0));
      expect(moveNowRect.width, greaterThan(200));

      final moveNowText = tester.widget<Text>(find.text('Move now'));
      final onlyNewText = tester.widget<Text>(find.text('Only new downloads'));
      expect(moveNowText.textAlign, TextAlign.center);
      expect(onlyNewText.textAlign, TextAlign.center);

      await tester.tap(onlyNewFinder);
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'LibraryScreen Offline tab warns when galleries remain in previous folder and Move migrates them',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('nh_lib_unmoved_');
      addTearDown(() {
        PaintingBinding.instance.imageCache.clear();
        try {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        } catch (_) {}
      });

      final oldRoot = Directory('${tempDir.path}/Download/NH Reader');
      final newRoot = Directory('${tempDir.path}/Documents/TargetFolder')
        ..createSync(recursive: true);
      final oldDir = Directory('${oldRoot.path}/902')
        ..createSync(recursive: true);
      final oldCover = File('${oldDir.path}/cover.png')
        ..writeAsBytesSync(_kOneByOnePng);

      final unmovedItem = OfflineGallery(
        id: 902,
        mediaId: '9002',
        title: 'Unmoved Gallery',
        coverPath: oldCover.path,
        pagePaths: [oldCover.path],
        totalBytes: oldCover.lengthSync(),
        downloadedAt: 1700000000,
      );

      SharedPreferences.setMockInitialValues({
        'nh_offline_galleries': [jsonEncode(unmovedItem.toJson())],
        'nh_app_settings': jsonEncode({
          'customOfflineDir': newRoot.path,
        }),
      });
      final prefs = await SharedPreferences.getInstance();

      final service = OfflineDownloadService(
        cdnManager: CdnManager(),
        ensurePermissionProvider: () async => true,
        customOfflineDirProvider: () => newRoot.path,
      );

      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            offlineDownloadServiceProvider.overrideWithValue(service),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return const MaterialApp(
                home: LibraryScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Offline'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('offline_migrate_banner')), findsOneWidget);
      expect(find.textContaining('not in'), findsOneWidget);

      await tester.tap(find.byKey(const Key('offline_migrate_button')));
      for (var i = 0; i < 30; i++) {
        await tester.pump();
        if (find.byKey(const Key('offline_migrate_banner')).evaluate().isEmpty) {
          break;
        }
        await tester.runAsync(
          () => Future.delayed(const Duration(milliseconds: 50)),
        );
      }
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('offline_migrate_banner')), findsNothing);
      final migrated = container.read(offlineDownloadsProvider).find(902)!;
      expect(
        OfflineDownloadService.isInsideDirectory(
          migrated.coverPath,
          newRoot.path,
        ),
        isTrue,
      );
      expect(oldDir.existsSync(), isFalse);
    },
  );
}
