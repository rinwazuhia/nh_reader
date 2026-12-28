import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/core/utils/gallery_language.dart';
import 'package:nh_reader/data/models/community.dart';
import 'package:nh_reader/data/models/gallery.dart';
import 'package:nh_reader/data/models/local_models.dart';
import 'package:nh_reader/presentation/screens/settings_screen.dart';
import 'package:nh_reader/presentation/widgets/gallery_card.dart';
import 'package:nh_reader/providers/core_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

GalleryListItem _sampleGallery({
  int id = 101,
  String englishTitle = 'Sample English Title',
  String? japaneseTitle = 'サンプル日本語タイトル',
  int numPages = 40,
  List<int> tagIds = const [],
  GallerySuggestionRef? suggestion,
}) {
  return GalleryListItem(
    id: id,
    mediaId: '999$id',
    englishTitle: englishTitle,
    japaneseTitle: japaneseTitle,
    thumbnail: '',
    thumbnailWidth: 250,
    thumbnailHeight: 350,
    numPages: numPages,
    numFavorites: 120,
    tagIds: tagIds,
    blacklisted: false,
    suggestion: suggestion,
  );
}

void main() {
  group('detectGalleryLanguage', () {
    test('detects EN, CN, JP, TL fallback, and null for unknown/empty', () {
      expect(detectGalleryLanguage(const []), isNull);
      expect(detectGalleryLanguage(const [1, 2, 3]), isNull);

      final en = detectGalleryLanguage(const [kEnglishTagId]);
      expect(en?.code, 'EN');
      expect(en?.isTranslated, isFalse);

      final enTl = detectGalleryLanguage(const [kEnglishTagId, kTranslatedTagId]);
      expect(enTl?.code, 'EN');
      expect(enTl?.isTranslated, isTrue);

      final cn = detectGalleryLanguage(const [kChineseTagId, kTranslatedTagId]);
      expect(cn?.code, 'CN');
      expect(cn?.isTranslated, isTrue);

      final jp = detectGalleryLanguage(const [kJapaneseTagId]);
      expect(jp?.code, 'JP');
      expect(jp?.isTranslated, isFalse);

      final tlOnly = detectGalleryLanguage(const [kTranslatedTagId]);
      expect(tlOnly?.code, 'TL');
      expect(tlOnly?.isTranslated, isTrue);
    });

    test('prioritizes EN > CN > JP > TL when multiple language tags exist', () {
      expect(
        detectGalleryLanguage(
          const [kJapaneseTagId, kChineseTagId, kEnglishTagId],
        )?.code,
        'EN',
      );
      expect(
        detectGalleryLanguage(const [kJapaneseTagId, kChineseTagId])?.code,
        'CN',
      );
    });
  });

  group('AppSettings.preferredTitle serialization', () {
    test('round-trips preferredTitle and defaults to english when missing', () {
      const jpSettings = AppSettings(preferredTitle: PreferredTitle.japanese);
      final encoded = jpSettings.toJson();
      expect(encoded['preferredTitle'], 'japanese');
      expect(
        AppSettings.fromJson(encoded).preferredTitle,
        PreferredTitle.japanese,
      );

      final legacy = AppSettings.fromJson(const {'perPage': 25});
      expect(legacy.preferredTitle, PreferredTitle.english);
    });
  });

  group('GalleryCard enhancements', () {
    testWidgets(
      'renders language badge with translate icon, offline badge, and reading progress',
      (tester) async {
        final offlineEntry = OfflineGallery(
          id: 501,
          mediaId: '5010',
          title: 'Offline Book',
          coverPath: '',
          pagePaths: const [],
          totalBytes: 1024,
          downloadedAt: 1700000000,
        );
        final historyEntry = ReadingHistoryItem(
          galleryId: 501,
          mediaId: '5010',
          title: 'Offline Book',
          thumbnail: '',
          numPages: 40,
          lastPage: 15,
          readAt: 1700000100,
        );

        SharedPreferences.setMockInitialValues({
          'nh_offline_galleries': [jsonEncode(offlineEntry.toJson())],
          'nh_reading_history': [jsonEncode(historyEntry.toJson())],
        });
        final prefs = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 160,
                    height: 250,
                    child: GalleryCard(
                      gallery: _sampleGallery(
                        id: 501,
                        numPages: 40,
                        tagIds: const [kEnglishTagId, kTranslatedTagId],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('gallery_lang_501')), findsOneWidget);
        expect(find.text('EN'), findsOneWidget);
        expect(find.byIcon(Icons.translate), findsOneWidget);
        expect(
          find.byKey(const ValueKey('gallery_offline_501')),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.download_done), findsOneWidget);
        expect(
          find.byKey(const ValueKey('gallery_progress_501')),
          findsOneWidget,
        );
        expect(find.text('15/40'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('gallery_progress_bar_501')),
          findsOneWidget,
        );

        final progressBar = tester.widget<LinearProgressIndicator>(
          find.byKey(const ValueKey('gallery_progress_bar_501')),
        );
        expect(progressBar.value, closeTo(15 / 40, 0.001));
      },
    );

    testWidgets(
      'renders pending suggestion strip and vote icons without overflow on narrow card',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              home: Scaffold(
                body: Row(
                  children: [
                    SizedBox(
                      width: 140,
                      height: 230,
                      child: GalleryCard(
                        gallery: _sampleGallery(
                          id: 601,
                          englishTitle:
                              'Very Long Gallery Title That Should Ellipsize Gracefully',
                          tagIds: const [kJapaneseTagId],
                          suggestion: const GallerySuggestionRef(
                            id: 'sug-1',
                            score: 4,
                            voterCount: 7,
                            myVote: 1,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 140,
                      height: 230,
                      child: GalleryCard(
                        gallery: _sampleGallery(
                          id: 602,
                          suggestion: const GallerySuggestionRef(
                            id: 'sug-2',
                            score: -2,
                            voterCount: 5,
                            myVote: -1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey('gallery_suggestion_601')),
          findsOneWidget,
        );
        expect(find.text('+4 (7)'), findsOneWidget);
        expect(
          tester
              .widget<Icon>(
                find.byKey(const ValueKey('gallery_suggestion_vote_601')),
              )
              .icon,
          Icons.thumb_up,
        );

        expect(
          find.byKey(const ValueKey('gallery_suggestion_602')),
          findsOneWidget,
        );
        expect(find.text('-2 (5)'), findsOneWidget);
        expect(
          tester
              .widget<Icon>(
                find.byKey(const ValueKey('gallery_suggestion_vote_602')),
              )
              .icon,
          Icons.thumb_down,
        );
      },
    );

    testWidgets(
      'displays japaneseTitle when preferredTitle is japanese with fallback to englishTitle',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'nh_app_settings': jsonEncode(
            const AppSettings(preferredTitle: PreferredTitle.japanese).toJson(),
          ),
        });
        final prefs = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              home: Scaffold(
                body: Row(
                  children: [
                    SizedBox(
                      width: 160,
                      height: 240,
                      child: GalleryCard(
                        gallery: _sampleGallery(
                          id: 701,
                          englishTitle: 'Fallback EN 1',
                          japaneseTitle: '日本語タイトル',
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 160,
                      height: 240,
                      child: GalleryCard(
                        gallery: _sampleGallery(
                          id: 702,
                          englishTitle: 'Fallback EN 2',
                          japaneseTitle: '   ',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('日本語タイトル'), findsOneWidget);
        expect(find.text('Fallback EN 1'), findsNothing);
        expect(find.text('Fallback EN 2'), findsOneWidget);
      },
    );

    testWidgets('SettingsScreen updates preferredTitle setting', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(home: SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('settings_preferred_title_tile')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('settings_preferred_title_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Japanese').last);
      await tester.pumpAndSettle();

      expect(find.text('Japanese (fallback to English)'), findsOneWidget);
      final saved = jsonDecode(prefs.getString('nh_app_settings')!)
          as Map<String, dynamic>;
      expect(saved['preferredTitle'], 'japanese');
    });
  });
}
