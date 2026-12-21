import 'dart:convert';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/core/storage/local_storage.dart';
import 'package:nh_reader/data/models/local_models.dart';
import 'package:nh_reader/presentation/screens/library_screen.dart';
import 'package:nh_reader/presentation/widgets/cdn_image.dart';
import 'package:nh_reader/providers/core_providers.dart';
import 'package:nh_reader/providers/gallery_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Minimal valid 1x1 transparent PNG.
const List<int> _kOneByOnePng = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
];

FileImage? _extractFileImage(Image widget) {
  final provider = widget.image;
  if (provider is FileImage) return provider;
  if (provider is ResizeImage && provider.imageProvider is FileImage) {
    return provider.imageProvider as FileImage;
  }
  return null;
}

void main() {
  test(
    'ReadingHistoryItem and OfflineGallery support backward compatibility and round-trip',
    () {
      final legacyHistory = ReadingHistoryItem.fromJson({
        'galleryId': 101,
        'mediaId': '202',
        'title': 'Legacy Gallery',
        'thumbnail': 'galleries/202/thumb.webp',
        'numPages': 12,
        'lastPage': 5,
        'readAt': 1700000000,
      });
      expect(legacyHistory.localCoverPath, '');

      final legacyOffline = OfflineGallery.fromJson({
        'id': 101,
        'mediaId': '202',
        'title': 'Legacy Offline',
        'coverPath': '/tmp/cover.webp',
        'pagePaths': ['/tmp/p1.webp'],
        'totalBytes': 1024,
        'downloadedAt': 1700000000,
      });
      expect(legacyOffline.thumbnail, '');

      const fullHistory = ReadingHistoryItem(
        galleryId: 101,
        mediaId: '202',
        title: 'Full Gallery',
        thumbnail: 'galleries/202/thumb.webp',
        localCoverPath: '/tmp/cover.webp',
        numPages: 12,
        lastPage: 5,
        readAt: 1700000000,
      );
      final parsedHistory = ReadingHistoryItem.fromJson(fullHistory.toJson());
      expect(parsedHistory.localCoverPath, '/tmp/cover.webp');
      expect(parsedHistory.thumbnail, 'galleries/202/thumb.webp');

      const fullOffline = OfflineGallery(
        id: 101,
        mediaId: '202',
        title: 'Full Offline',
        thumbnail: 'galleries/202/thumb.webp',
        coverPath: '/tmp/cover.webp',
        pagePaths: ['/tmp/p1.webp'],
        totalBytes: 1024,
        downloadedAt: 1700000000,
      );
      final parsedOffline = OfflineGallery.fromJson(fullOffline.toJson());
      expect(parsedOffline.thumbnail, 'galleries/202/thumb.webp');
      expect(parsedOffline.coverPath, '/tmp/cover.webp');
    },
  );

  test(
    'ReadingHistoryNotifier.record preserves existing thumbnail when called with empty thumbnail and updates localCoverPath',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorage(prefs);
      final notifier = ReadingHistoryNotifier(storage);

      await notifier.record(
        galleryId: 500,
        mediaId: '999',
        title: 'My Gallery',
        thumbnail: 'galleries/999/thumb.webp',
        numPages: 20,
        lastPage: 3,
      );

      await notifier.record(
        galleryId: 500,
        mediaId: '999',
        title: 'My Gallery',
        thumbnail: '',
        localCoverPath: '/offline/500/cover.webp',
        numPages: 20,
        lastPage: 10,
      );

      expect(notifier.state.length, 1);
      final item = notifier.state.first;
      expect(item.thumbnail, 'galleries/999/thumb.webp');
      expect(item.localCoverPath, '/offline/500/cover.webp');
      expect(item.lastPage, 10);
    },
  );

  testWidgets(
    'History tab renders offline local cover for legacy history item with empty thumbnail',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('nh_history_test_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final coverFile = File('${tempDir.path}${Platform.pathSeparator}cover.png');
      coverFile.writeAsBytesSync(_kOneByOnePng);

      final offlineItem = OfflineGallery(
        id: 777,
        mediaId: '888',
        title: 'Offline Legacy Gallery',
        coverPath: coverFile.path,
        pagePaths: [coverFile.path],
        totalBytes: coverFile.lengthSync(),
        downloadedAt: 1700000000,
      );
      const historyItem = ReadingHistoryItem(
        galleryId: 777,
        mediaId: '888',
        title: 'Offline Legacy Gallery',
        thumbnail: '',
        localCoverPath: '',
        numPages: 1,
        lastPage: 1,
        readAt: 1700000100,
      );

      SharedPreferences.setMockInitialValues({
        'nh_offline_galleries': [jsonEncode(offlineItem.toJson())],
        'nh_reading_history': [jsonEncode(historyItem.toJson())],
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: const MaterialApp(
            home: LibraryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      expect(find.text('Offline Legacy Gallery'), findsOneWidget);
      expect(find.byIcon(Icons.image_outlined), findsNothing);

      final images = tester.widgetList<Image>(find.byType(Image)).toList();
      final matched = images
          .map(_extractFileImage)
          .whereType<FileImage>()
          .any((fi) => fi.file.path == coverFile.path);
      expect(matched, isTrue);
    },
  );

  testWidgets(
    'Opening offline gallery from Offline tab records localCoverPath and renders cover in History tab',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('nh_offline_open_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final coverFile = File('${tempDir.path}${Platform.pathSeparator}cover.png');
      coverFile.writeAsBytesSync(_kOneByOnePng);

      final offlineItem = OfflineGallery(
        id: 888,
        mediaId: '999',
        title: 'Opened From Offline',
        thumbnail: 'galleries/999/thumb.webp',
        coverPath: coverFile.path,
        pagePaths: [coverFile.path],
        totalBytes: coverFile.lengthSync(),
        downloadedAt: 1700000000,
      );

      SharedPreferences.setMockInitialValues({
        'nh_offline_galleries': [jsonEncode(offlineItem.toJson())],
      });
      final prefs = await SharedPreferences.getInstance();

      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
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

      await tester.tap(find.text('Opened From Offline'));
      await tester.pumpAndSettle();
      // Allow any debounce timers to flush cleanly.
      await tester.pump(const Duration(milliseconds: 500));

      final recorded = container.read(readingHistoryProvider);
      expect(recorded.length, 1);
      expect(recorded.first.galleryId, 888);
      expect(recorded.first.localCoverPath, coverFile.path);
      expect(recorded.first.thumbnail, 'galleries/999/thumb.webp');

      // Pop ReaderScreen back to LibraryScreen.
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      expect(find.text('Opened From Offline'), findsOneWidget);
      final images = tester.widgetList<Image>(find.byType(Image)).toList();
      final matched = images
          .map(_extractFileImage)
          .whereType<FileImage>()
          .any((fi) => fi.file.path == coverFile.path);
      expect(matched, isTrue);
    },
  );

  testWidgets(
    'CdnImage falls back to CachedNetworkImage when localFilePath does not exist',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 100,
                height: 140,
                child: CdnImage(
                  localFilePath:
                      'Z:\\non_existent_dir_12345\\missing_cover.png',
                  relativePath: 'galleries/123/thumb.webp',
                  isThumb: true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CachedNetworkImage), findsOneWidget);
    },
  );
}
