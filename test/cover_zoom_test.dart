import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/data/models/gallery.dart';
import 'package:nh_reader/presentation/screens/cover_viewer_screen.dart';
import 'package:nh_reader/presentation/screens/gallery_detail_screen.dart';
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

GalleryDetail _mockDetail() {
  return const GalleryDetail(
    id: 704533,
    mediaId: '4392202',
    title: GalleryTitle(
      english: 'Sample Gallery For Zoom',
      japanese: 'サンプル',
      pretty: 'Sample Gallery',
    ),
    cover: CoverInfo(path: '', width: 350, height: 500),
    thumbnail: CoverInfo(path: '', width: 250, height: 350),
    scanlator: '',
    uploadDate: 1700000000,
    tags: [],
    numPages: 1,
    numFavorites: 42,
    pages: [],
  );
}

Future<void> _doubleTapAt(WidgetTester tester, Offset pos) async {
  await tester.tapAt(pos);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tapAt(pos);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Tapping cover on GalleryDetailScreen opens CoverViewerScreen and close button dismisses it',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            galleryDetailProvider(704533).overrideWith(
              (ref) async => _mockDetail(),
            ),
          ],
          child: const MaterialApp(
            home: GalleryDetailScreen(galleryId: 704533),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('gallery_detail_cover')), findsOneWidget);

      await tester.tap(find.byKey(const Key('gallery_detail_cover')));
      await tester.pumpAndSettle();

      expect(find.byType(CoverViewerScreen), findsOneWidget);
      expect(find.byKey(const Key('cover_viewer_interactive')), findsOneWidget);

      await tester.tap(find.byKey(const Key('cover_viewer_close')));
      await tester.pumpAndSettle();

      expect(find.byType(CoverViewerScreen), findsNothing);
    },
  );

  testWidgets(
    'CoverViewerScreen double-tap zooms to 2.5x, shows reset button, and reset button returns scale to 1.0',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('nh_cover_zoom_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final coverFile = File('${tempDir.path}${Platform.pathSeparator}cover.png');
      coverFile.writeAsBytesSync(_kOneByOnePng);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            home: CoverViewerScreen(
              heroTag: 'test-cover',
              title: 'Zoom Test Cover',
              localFilePath: coverFile.path,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final interactiveFinder = find.byKey(const Key('cover_viewer_interactive'));
      InteractiveViewer viewer = tester.widget(interactiveFinder);
      expect(viewer.transformationController!.value.getMaxScaleOnAxis(), closeTo(1.0, 0.01));
      expect(find.byKey(const Key('cover_viewer_reset')), findsNothing);

      final center = tester.getCenter(interactiveFinder);
      await _doubleTapAt(tester, center);

      viewer = tester.widget(interactiveFinder);
      expect(viewer.transformationController!.value.getMaxScaleOnAxis(), closeTo(2.5, 0.05));
      expect(find.byKey(const Key('cover_viewer_reset')), findsOneWidget);

      await tester.tap(find.byKey(const Key('cover_viewer_reset')));
      await tester.pumpAndSettle();

      viewer = tester.widget(interactiveFinder);
      expect(viewer.transformationController!.value.getMaxScaleOnAxis(), closeTo(1.0, 0.01));
      expect(find.byKey(const Key('cover_viewer_reset')), findsNothing);
    },
  );

  testWidgets(
    'CoverViewerScreen second double-tap resets zoom back to 1.0',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('nh_cover_zoom_2_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final coverFile = File('${tempDir.path}${Platform.pathSeparator}cover.png');
      coverFile.writeAsBytesSync(_kOneByOnePng);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            home: CoverViewerScreen(
              heroTag: 'test-cover-2',
              title: 'Zoom Toggle Cover',
              localFilePath: coverFile.path,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final interactiveFinder = find.byKey(const Key('cover_viewer_interactive'));
      final center = tester.getCenter(interactiveFinder);

      // Zoom in to 2.5x
      await _doubleTapAt(tester, center);
      InteractiveViewer viewer = tester.widget(interactiveFinder);
      expect(viewer.transformationController!.value.getMaxScaleOnAxis(), closeTo(2.5, 0.05));

      // Second double-tap zooms back out to 1.0x
      await _doubleTapAt(tester, center);
      viewer = tester.widget(interactiveFinder);
      expect(viewer.transformationController!.value.getMaxScaleOnAxis(), closeTo(1.0, 0.01));
      expect(find.byKey(const Key('cover_viewer_reset')), findsNothing);
    },
  );
}
