import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/core/network/cdn_manager.dart';
import 'package:nh_reader/core/network/dio_client.dart';
import 'package:nh_reader/core/storage/auth_storage.dart';
import 'package:nh_reader/core/utils/formatters.dart';
import 'package:nh_reader/data/api/gallery_api.dart';
import 'package:nh_reader/data/models/comment.dart';
import 'package:nh_reader/data/models/gallery.dart';
import 'package:nh_reader/data/models/local_models.dart';
import 'package:nh_reader/data/models/pagination.dart';
import 'package:nh_reader/data/models/tag.dart';
import 'package:nh_reader/data/models/user.dart';
import 'package:nh_reader/data/services/offline_download_service.dart';
import 'package:nh_reader/presentation/screens/gallery_detail_screen.dart';
import 'package:nh_reader/presentation/screens/search_screen.dart';
import 'package:nh_reader/providers/core_providers.dart';
import 'package:nh_reader/providers/gallery_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingGalleryApi extends GalleryApi {
  String? lastQuery;
  int? lastPage;

  _RecordingGalleryApi() : super(DioClient(authStorage: AuthStorage()));

  @override
  Future<PaginatedResponse<GalleryListItem>> search({
    required String query,
    String sort = 'date',
    int page = 1,
  }) async {
    lastQuery = query;
    lastPage = page;
    return const PaginatedResponse<GalleryListItem>(
      result: [],
      numPages: 1,
      perPage: 25,
      total: 0,
    );
  }
}

class _CancelledDownloadService extends OfflineDownloadService {
  _CancelledDownloadService() : super(cdnManager: CdnManager());

  @override
  Future<OfflineGallery> downloadGallery(
    GalleryDetail gallery, {
    required void Function(int completed, int total) onProgress,
    required CancelToken cancelToken,
    int preferredThumbIndex = 0,
    int preferredImageIndex = 0,
  }) async {
    throw DioException(
      requestOptions: RequestOptions(path: 'https://i1.nhentai.net/test.webp'),
      type: DioExceptionType.cancel,
    );
  }
}

GalleryDetail _sampleDetail({required int uploadDate}) {
  return GalleryDetail(
    id: 704533,
    mediaId: '4392202',
    title: const GalleryTitle(
      english: 'Sample Gallery Detail UX',
      japanese: null,
      pretty: 'Sample Gallery',
    ),
    cover: const CoverInfo(path: '', width: 350, height: 500),
    thumbnail: const CoverInfo(path: '', width: 250, height: 350),
    scanlator: '',
    uploadDate: uploadDate,
    tags: const [
      TagModel(
        id: 1,
        type: 'language',
        name: 'english',
        slug: 'english',
        url: '/language/english/',
        count: 1000,
      ),
      TagModel(
        id: 2,
        type: 'category',
        name: 'doujinshi',
        slug: 'doujinshi',
        url: '/category/doujinshi/',
        count: 2000,
      ),
    ],
    numPages: 32,
    numFavorites: 1200,
    pages: const [
      PageInfo(
        number: 1,
        path: '',
        width: 1000,
        height: 1400,
        thumbnail: '',
        thumbnailWidth: 200,
        thumbnailHeight: 280,
      ),
    ],
  );
}

void main() {
  test('Formatters.detailedRelativeUnixTime and formatFullUploadDate format full dates and elapsed Y/M/D', () {
    final now = DateTime(2026, 12, 17, 12, 0);

    final twoYears = DateTime(2024, 1, 15, 12, 0).millisecondsSinceEpoch ~/ 1000;
    expect(
      Formatters.formatFullUploadDate(twoYears, now: now),
      '15 Jan 2024 • 2y 11mo 2d ago',
    );

    final threeMonths = DateTime(2026, 9, 12, 12, 0).millisecondsSinceEpoch ~/ 1000;
    expect(
      Formatters.formatFullUploadDate(threeMonths, now: now),
      '12 Sep 2026 • 3mo 5d ago',
    );

    final twelveDays = DateTime(2026, 12, 5, 12, 0).millisecondsSinceEpoch ~/ 1000;
    expect(
      Formatters.formatFullUploadDate(twelveDays, now: now),
      '5 Dec 2026 • 12d ago',
    );

    final fourHours = DateTime(2026, 12, 17, 8, 0).millisecondsSinceEpoch ~/ 1000;
    expect(
      Formatters.formatFullUploadDate(fourHours, now: now),
      '17 Dec 2026 • 4h ago',
    );
  });

  testWidgets(
    'GalleryDetailScreen shows full upload date, non-abbreviated Continue button, and clickable Pages filter below Category',
    (tester) async {
      final uploadUnix = DateTime(2024, 1, 15, 12, 0).millisecondsSinceEpoch ~/ 1000;
      const history = ReadingHistoryItem(
        galleryId: 704533,
        mediaId: '4392202',
        title: 'Sample Gallery Detail UX',
        thumbnail: '',
        numPages: 32,
        lastPage: 18,
        readAt: 1700000000,
      );

      SharedPreferences.setMockInitialValues({
        'nh_reading_history': [jsonEncode(history.toJson())],
      });
      final prefs = await SharedPreferences.getInstance();
      final fakeApi = _RecordingGalleryApi();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            galleryApiProvider.overrideWithValue(fakeApi),
            galleryDetailProvider(704533).overrideWith(
              (ref) async => _sampleDetail(uploadDate: uploadUnix),
            ),
          ],
          child: const MaterialApp(
            home: GalleryDetailScreen(galleryId: 704533),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Top metadata keeps "32 pages" and shows full upload date + elapsed duration.
      expect(find.text('32 pages'), findsOneWidget);
      expect(
        find.text(Formatters.formatFullUploadDate(uploadUnix)),
        findsOneWidget,
      );

      // Non-abbreviated Continue button.
      expect(find.text('Continue • Page 18'), findsOneWidget);

      // Pages section appears below Category.
      final categoryTop = tester.getTopLeft(find.text('Category')).dy;
      final pagesLabelTop = tester.getTopLeft(find.text('Pages')).dy;
      expect(pagesLabelTop, greaterThan(categoryTop));

      final pagesChip = find.byKey(const Key('gallery_detail_pages_filter_chip'));
      expect(pagesChip, findsOneWidget);
      expect(
        find.descendant(of: pagesChip, matching: find.text('32')),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        pagesChip,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.tap(pagesChip);
      await tester.pumpAndSettle();

      expect(find.byType(SearchScreen), findsOneWidget);
      expect(fakeApi.lastQuery, 'pages:32');
      expect(fakeApi.lastPage, 1);
    },
  );

  testWidgets(
    'Cancelling offline download shows clean "Download cancelled" SnackBar without Dio details',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final uploadUnix = DateTime(2025, 6, 1, 12, 0).millisecondsSinceEpoch ~/ 1000;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            offlineDownloadServiceProvider.overrideWithValue(
              _CancelledDownloadService(),
            ),
            galleryDetailProvider(704533).overrideWith(
              (ref) async => _sampleDetail(uploadDate: uploadUnix),
            ),
          ],
          child: const MaterialApp(
            home: GalleryDetailScreen(galleryId: 704533),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.download_for_offline_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Download cancelled'), findsOneWidget);
      expect(find.textContaining('DioException'), findsNothing);
    },
  );

  testWidgets(
    'Comment avatar sits at the top beside username above multi-line comment body',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final uploadUnix = DateTime(2025, 6, 1, 12, 0).millisecondsSinceEpoch ~/ 1000;
      final base = _sampleDetail(uploadDate: uploadUnix);
      final detailWithLongComment = GalleryDetail(
        id: base.id,
        mediaId: base.mediaId,
        title: base.title,
        cover: base.cover,
        thumbnail: base.thumbnail,
        scanlator: base.scanlator,
        uploadDate: base.uploadDate,
        tags: base.tags,
        numPages: base.numPages,
        numFavorites: base.numFavorites,
        pages: base.pages,
        commentCount: 1,
        comments: const [
          CommentModel(
            id: 42,
            galleryId: 704533,
            poster: UserPublic(
              id: 7,
              username: 'long_commenter',
              slug: 'long-commenter',
              avatarUrl: '',
              isStaff: true,
            ),
            postDate: 1700000000,
            body:
                'Line 1 of a very long comment.\n'
                'Line 2 explaining details about the artwork.\n'
                'Line 3 praising the shading and composition.\n'
                'Line 4 noting the translation quality.\n'
                'Line 5 recommending similar works.\n'
                'Line 6 wrapping up the review cleanly.',
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            galleryDetailProvider(704533).overrideWith(
              (ref) async => detailWithLongComment,
            ),
          ],
          child: const MaterialApp(
            home: GalleryDetailScreen(galleryId: 704533),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cardFinder = find.byKey(const ValueKey('gallery_comment_card_42'));
      await tester.scrollUntilVisible(
        cardFinder,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      final avatarRect =
          tester.getRect(find.byKey(const ValueKey('comment_avatar_42')));
      final usernameRect =
          tester.getRect(find.byKey(const ValueKey('comment_username_42')));
      final bodyRect =
          tester.getRect(find.byKey(const ValueKey('comment_body_42')));

      expect(avatarRect.right, lessThan(usernameRect.left));
      expect((avatarRect.center.dy - usernameRect.center.dy).abs(), lessThan(20));
      expect(avatarRect.bottom, lessThanOrEqualTo(bodyRect.top + 4));
      expect(find.byKey(const Key('role_badge_staff')), findsOneWidget);
    },
  );
}
