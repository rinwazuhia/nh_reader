import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/data/models/gallery.dart';
import 'package:nh_reader/presentation/screens/reader_screen.dart';
import 'package:nh_reader/providers/core_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<PageInfo> _buildPages(int count) {
  return List.generate(
    count,
    (i) => PageInfo(
      number: i + 1,
      path: '',
      width: 1000,
      height: 1400,
      thumbnail: '',
      thumbnailWidth: 200,
      thumbnailHeight: 280,
    ),
  );
}

const List<int> _kOneByOnePng = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
];

Future<void> _doubleTapAt(WidgetTester tester, Offset pos) async {
  await tester.tapAt(pos);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tapAt(pos);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Vertical Webtoon preserves page on mode switch and responds to bottom Slider',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            home: ReaderScreen(
              galleryId: 704533,
              mediaId: '4392202',
              title: 'Test Gallery',
              thumbnail: '',
              onlinePages: _buildPages(45),
              initialPage: 16, // 17 / 45
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Starts at 17 / 45 in Horizontal LTR mode.
      expect(find.text('17 / 45'), findsOneWidget);

      // Switch to Vertical Webtoon via the top-right mode menu.
      await tester.tap(find.byIcon(Icons.chrome_reader_mode));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vertical Webtoon'));
      await tester.pumpAndSettle();

      // Must stay on 17 / 45 and scroll the vertical CustomScrollView to page 17.
      expect(find.text('17 / 45'), findsOneWidget);
      final verticalScrollable = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        ),
      );
      final offsetAt17 = verticalScrollable.position.pixels;
      expect(offsetAt17, greaterThan(0));

      // Scrub the bottom Slider to page 30 (index 29).
      final sliderFinder = find.byType(Slider);
      final slider = tester.widget<Slider>(sliderFinder);
      slider.onChanged?.call(29.0);
      await tester.pumpAndSettle();

      expect(find.text('30 / 45'), findsOneWidget);
      final offsetAt30 = verticalScrollable.position.pixels;
      expect(offsetAt30, greaterThan(offsetAt17));

      // Switch back to Horizontal (Left -> Right) and ensure 30 / 45 is preserved.
      await tester.tap(find.byIcon(Icons.chrome_reader_mode));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Horizontal (Left -> Right)'));
      await tester.pumpAndSettle();

      expect(find.text('30 / 45'), findsOneWidget);

      // Flush debounce timer before widget disposal.
      await tester.pump(const Duration(milliseconds: 500));
    },
  );

  testWidgets(
    'Vertical Webtoon supports double-tap zoom, locks scroll while zoomed, and resets via HUD button',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            home: ReaderScreen(
              galleryId: 704534,
              mediaId: '4392203',
              title: 'Vertical Zoom Test',
              thumbnail: '',
              onlinePages: _buildPages(10),
              initialPage: 0,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Vertical Webtoon mode.
      await tester.tap(find.byIcon(Icons.chrome_reader_mode));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vertical Webtoon'));
      await tester.pumpAndSettle();

      final ivFinder = find.byKey(const Key('reader_vertical_interactive'));
      expect(ivFinder, findsOneWidget);
      expect(find.byKey(const Key('reader_reset_zoom')), findsNothing);

      InteractiveViewer iv = tester.widget(ivFinder);
      expect(iv.transformationController!.value.getMaxScaleOnAxis(), closeTo(1.0, 0.01));

      // Double-tap center of the vertical reader.
      await _doubleTapAt(tester, tester.getCenter(ivFinder));

      iv = tester.widget(ivFinder);
      expect(iv.transformationController!.value.getMaxScaleOnAxis(), closeTo(2.5, 0.05));
      expect(find.byKey(const Key('reader_reset_zoom')), findsOneWidget);

      final lockedScrollView = tester.widget<CustomScrollView>(find.byType(CustomScrollView));
      expect(lockedScrollView.physics, isA<NeverScrollableScrollPhysics>());

      // Reset zoom via HUD button.
      await tester.tap(find.byKey(const Key('reader_reset_zoom')));
      await tester.pumpAndSettle();

      iv = tester.widget(ivFinder);
      expect(iv.transformationController!.value.getMaxScaleOnAxis(), closeTo(1.0, 0.01));
      expect(find.byKey(const Key('reader_reset_zoom')), findsNothing);

      final unlockedScrollView = tester.widget<CustomScrollView>(find.byType(CustomScrollView));
      expect(unlockedScrollView.physics, isNull);

      await tester.pump(const Duration(milliseconds: 500));
    },
  );

  testWidgets(
    'Horizontal LTR double-tap near left edge zooms without flipping page and locks PageView until reset',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            home: ReaderScreen(
              galleryId: 704535,
              mediaId: '4392204',
              title: 'Horizontal Zoom Test',
              thumbnail: '',
              onlinePages: _buildPages(10),
              initialPage: 1, // 2 / 10
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 / 10'), findsOneWidget);
      final ivFinder = find.byKey(const Key('reader_page_interactive_1'));
      expect(ivFinder, findsOneWidget);

      final centerY = tester.getCenter(ivFinder).dy;
      await _doubleTapAt(tester, Offset(20, centerY));

      // Must remain on page 2 / 10 and zoom to 2.5x.
      expect(find.text('2 / 10'), findsOneWidget);
      InteractiveViewer iv = tester.widget(ivFinder);
      expect(iv.transformationController!.value.getMaxScaleOnAxis(), closeTo(2.5, 0.05));
      expect(find.byKey(const Key('reader_reset_zoom')), findsOneWidget);

      final lockedPageView = tester.widget<PageView>(find.byType(PageView));
      expect(lockedPageView.physics, isA<NeverScrollableScrollPhysics>());

      // Second double-tap zooms back out to 1.0x and unlocks PageView.
      await _doubleTapAt(tester, Offset(20, centerY));

      iv = tester.widget(ivFinder);
      expect(iv.transformationController!.value.getMaxScaleOnAxis(), closeTo(1.0, 0.01));
      expect(find.byKey(const Key('reader_reset_zoom')), findsNothing);

      final unlockedPageView = tester.widget<PageView>(find.byType(PageView));
      expect(unlockedPageView.physics, isA<PageScrollPhysics>());

      await tester.pump(const Duration(milliseconds: 500));
    },
  );

  testWidgets(
    'Offline gallery in Vertical Webtoon mode supports double-tap zoom and HUD reset',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('nh_reader_offline_zoom_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final pageFile = File('${tempDir.path}${Platform.pathSeparator}page_1.png');
      pageFile.writeAsBytesSync(_kOneByOnePng);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            home: ReaderScreen(
              galleryId: 704536,
              mediaId: '4392205',
              title: 'Offline Vertical Zoom Test',
              thumbnail: '',
              localCoverPath: pageFile.path,
              offlinePagePaths: [pageFile.path, pageFile.path],
              initialPage: 0,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.chrome_reader_mode));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vertical Webtoon'));
      await tester.pumpAndSettle();

      final ivFinder = find.byKey(const Key('reader_vertical_interactive'));
      await _doubleTapAt(tester, tester.getCenter(ivFinder));

      InteractiveViewer iv = tester.widget(ivFinder);
      expect(iv.transformationController!.value.getMaxScaleOnAxis(), closeTo(2.5, 0.05));
      expect(find.byKey(const Key('reader_reset_zoom')), findsOneWidget);

      await tester.tap(find.byKey(const Key('reader_reset_zoom')));
      await tester.pumpAndSettle();

      iv = tester.widget(ivFinder);
      expect(iv.transformationController!.value.getMaxScaleOnAxis(), closeTo(1.0, 0.01));
      expect(find.byKey(const Key('reader_reset_zoom')), findsNothing);

      await tester.pump(const Duration(milliseconds: 500));
    },
  );

  testWidgets(
    'Opening Vertical Webtoon directly at page 20/45 starts at page 20 on frame 1 without building pages 1-2',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'nh_app_settings': jsonEncode({'readerMode': 'vertical'}),
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            home: ReaderScreen(
              galleryId: 704537,
              mediaId: '4392206',
              title: 'Direct Vertical Page 20',
              thumbnail: '',
              onlinePages: _buildPages(45),
              initialPage: 19, // 20 / 45
            ),
          ),
        ),
      );

      // Frame 1: must already be scrolled to page 20 and never build page 1 or 2.
      expect(find.byKey(const Key('reader_vertical_page_0')), findsNothing);
      expect(find.byKey(const Key('reader_vertical_page_1')), findsNothing);
      expect(find.byKey(const Key('reader_vertical_page_19')), findsOneWidget);
      expect(find.text('20 / 45'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reader_vertical_page_0')), findsNothing);
      expect(find.byKey(const Key('reader_vertical_page_1')), findsNothing);
      expect(find.byKey(const Key('reader_vertical_page_19')), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 500));
    },
  );
}
