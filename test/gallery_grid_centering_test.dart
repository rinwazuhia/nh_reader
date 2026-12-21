import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/data/models/gallery.dart';
import 'package:nh_reader/presentation/widgets/gallery_card.dart';
import 'package:nh_reader/presentation/widgets/gallery_grid.dart';
import 'package:nh_reader/providers/core_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<GalleryListItem> _buildItems(int count) {
  return List.generate(
    count,
    (i) => GalleryListItem(
      id: 1000 + i,
      mediaId: '${2000 + i}',
      englishTitle: 'Gallery Item ${i + 1}',
      thumbnail: '',
      thumbnailWidth: 250,
      thumbnailHeight: 350,
      numPages: 20,
      numFavorites: 10,
      tagIds: const [],
      blacklisted: false,
    ),
  );
}

void main() {
  testWidgets(
    'GalleryGrid with 3 items centers the lone 3rd item horizontally with matching card width',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: GalleryGrid(items: _buildItems(3)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final card1Rect = tester.getRect(find.byType(GalleryCard).at(0));
      final card2Rect = tester.getRect(find.byType(GalleryCard).at(1));
      final card3Rect = tester.getRect(find.byType(GalleryCard).at(2));

      // First two cards sit side-by-side in row 1.
      expect(card1Rect.top, closeTo(card2Rect.top, 0.5));
      expect(card1Rect.left, lessThan(card2Rect.left));

      // 3rd lone card sits on row 2, centered horizontally with identical width.
      expect(card3Rect.top, greaterThan(card1Rect.bottom));
      expect(card3Rect.width, closeTo(card1Rect.width, 1.0));
      expect(card3Rect.center.dx, closeTo(200.0, 1.0));
    },
  );

  testWidgets(
    'SliverGalleryGrid with 25 items centers the 25th item horizontally at the bottom',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final items = _buildItems(25);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: CustomScrollView(
                slivers: [
                  SliverGalleryGrid(items: items),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final firstCardWidth =
          tester.getRect(find.widgetWithText(GalleryCard, 'Gallery Item 1')).width;

      await tester.scrollUntilVisible(
        find.text('Gallery Item 25'),
        300,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();

      final card25Rect =
          tester.getRect(find.widgetWithText(GalleryCard, 'Gallery Item 25'));
      expect(card25Rect.width, closeTo(firstCardWidth, 1.0));
      expect(card25Rect.center.dx, closeTo(200.0, 1.0));
    },
  );

  testWidgets(
    'GalleryGrid with 4 items renders 2 full rows without centering a lone item',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: GalleryGrid(items: _buildItems(4)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final card1Rect = tester.getRect(find.byType(GalleryCard).at(0));
      final card2Rect = tester.getRect(find.byType(GalleryCard).at(1));
      final card3Rect = tester.getRect(find.byType(GalleryCard).at(2));
      final card4Rect = tester.getRect(find.byType(GalleryCard).at(3));

      expect(card3Rect.top, closeTo(card4Rect.top, 0.5));
      expect(card3Rect.left, closeTo(card1Rect.left, 1.0));
      expect(card4Rect.left, closeTo(card2Rect.left, 1.0));
    },
  );
}
