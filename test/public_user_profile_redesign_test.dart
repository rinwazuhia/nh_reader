import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/core/network/dio_client.dart';
import 'package:nh_reader/core/storage/auth_storage.dart';
import 'package:nh_reader/core/utils/formatters.dart';
import 'package:nh_reader/data/api/gallery_api.dart';
import 'package:nh_reader/data/api/user_api.dart';
import 'package:nh_reader/data/models/gallery.dart';
import 'package:nh_reader/data/models/pagination.dart';
import 'package:nh_reader/data/models/user.dart';
import 'package:nh_reader/presentation/screens/account/public_user_screen.dart';
import 'package:nh_reader/presentation/screens/search_screen.dart';
import 'package:nh_reader/presentation/widgets/gallery_card.dart';
import 'package:nh_reader/presentation/widgets/user_role_badges.dart';
import 'package:nh_reader/providers/core_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeUserApi extends UserApi {
  final UserProfile profile;

  _FakeUserApi(this.profile) : super(DioClient(authStorage: AuthStorage()));

  @override
  Future<UserProfile> getUserProfile(int userId, String slug) async => profile;
}

class _FakeGalleryApi extends GalleryApi {
  String? lastSearchQuery;

  _FakeGalleryApi() : super(DioClient(authStorage: AuthStorage()));

  @override
  Future<PaginatedResponse<GalleryListItem>> search({
    required String query,
    String sort = 'date',
    int page = 1,
  }) async {
    lastSearchQuery = query;
    return const PaginatedResponse(
      result: [],
      numPages: 1,
      perPage: 25,
      total: 0,
    );
  }
}

void main() {
  group('User profile helpers', () {
    test('parseFavoriteTags splits, trims, removes #, and deduplicates', () {
      expect(parseFavoriteTags('   '), isEmpty);
      expect(
        parseFavoriteTags('full color, #big breasts; Full Color\nsole female'),
        ['full color', 'big breasts', 'sole female'],
      );
    });

    test('formatFavoriteTagSearchQuery quotes multi-word tags safely', () {
      expect(formatFavoriteTagSearchQuery('sole'), 'sole');
      expect(formatFavoriteTagSearchQuery('big breasts'), '"big breasts"');
      expect(
        formatFavoriteTagSearchQuery('language:english'),
        'language:english',
      );
      expect(formatFavoriteTagSearchQuery('"exact phrase"'), '"exact phrase"');
    });

    test('RecentFavorite.toGalleryListItem preserves gallery metadata', () {
      const fav = RecentFavorite(
        id: 42,
        mediaId: '4200',
        thumbnail: 'galleries/4200/thumb.jpg',
        thumbnailWidth: 250,
        thumbnailHeight: 350,
        englishTitle: 'Favorite Book',
        japaneseTitle: 'お気に入り',
        numPages: 24,
        tagIds: [12227, 17249],
      );
      final item = fav.toGalleryListItem();
      expect(item.id, 42);
      expect(item.mediaId, '4200');
      expect(item.englishTitle, 'Favorite Book');
      expect(item.japaneseTitle, 'お気に入り');
      expect(item.numPages, 24);
      expect(item.tagIds, [12227, 17249]);
      expect(item.blacklisted, isFalse);
    });
  });

  testWidgets('UserRoleBadges formats roles and deduplicates staff/superuser',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              UserRoleBadges(),
              UserRoleBadges(
                isSuperuser: true,
                isStaff: true,
                roles: ['staff', 'tag_moderator', 'community-lead'],
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('role_badge_superuser')), findsOneWidget);
    expect(find.byKey(const Key('role_badge_staff')), findsOneWidget);
    expect(find.text('SUPERUSER'), findsOneWidget);
    expect(find.text('STAFF'), findsOneWidget);
    expect(find.text('Tag Moderator'), findsOneWidget);
    expect(find.text('Community Lead'), findsOneWidget);
  });

  testWidgets(
    'PublicUserScreen renders role badges, bio, favorite tags, GalleryCard grid, and comment timestamp',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final commentTime =
          DateTime.now().subtract(const Duration(hours: 3)).millisecondsSinceEpoch ~/
              1000;
      final profile = UserProfile(
        id: 77,
        username: 'alice_mod',
        slug: 'alice-mod',
        avatarUrl: '',
        isSuperuser: true,
        isStaff: true,
        roles: const ['tag_moderator'],
        dateJoined: 1700000000,
        about: 'Curating tags and reading daily.',
        favoriteTags: 'big breasts, sole female',
        recentFavorites: const [
          RecentFavorite(
            id: 5001,
            mediaId: '50010',
            thumbnail: '',
            thumbnailWidth: 250,
            thumbnailHeight: 350,
            englishTitle: 'Alice Favorite Gallery',
            numPages: 36,
            tagIds: [12227],
          ),
        ],
        recentComments: [
          RecentComment(
            id: 901,
            galleryId: 5001,
            body: 'Great art and pacing!',
            postDate: commentTime,
            galleryTitle: 'Alice Favorite Gallery',
          ),
        ],
      );
      final fakeGalleryApi = _FakeGalleryApi();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            userApiProvider.overrideWithValue(_FakeUserApi(profile)),
            galleryApiProvider.overrideWithValue(fakeGalleryApi),
          ],
          child: const MaterialApp(
            home: PublicUserScreen(
              userId: 77,
              slug: 'alice-mod',
              username: 'alice_mod',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('public_user_open_web')), findsOneWidget);
      expect(find.text('SUPERUSER'), findsOneWidget);
      expect(find.text('STAFF'), findsOneWidget);
      expect(find.text('Tag Moderator'), findsOneWidget);
      expect(find.text('Curating tags and reading daily.'), findsOneWidget);
      expect(find.text('1 favorites'), findsOneWidget);
      expect(find.text('1 comments'), findsOneWidget);

      // Recent favorites rendered using GalleryCard with language badge.
      expect(find.byType(GalleryCard), findsOneWidget);
      expect(find.byKey(const ValueKey('gallery_lang_5001')), findsOneWidget);

      // Scroll to Recent Comments and verify timestamp renders.
      final mainScrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('user_comment_card_901')),
        200,
        scrollable: mainScrollable,
      );
      await tester.pumpAndSettle();

      expect(find.text('Great art and pacing!'), findsOneWidget);
      expect(
        find.text(Formatters.relativeUnixTime(commentTime)),
        findsOneWidget,
      );

      // Scroll back up and tap favorite tag chip -> opens SearchScreen.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('favorite_tag_chip_big breasts')),
        -250,
        scrollable: mainScrollable,
      );
      await tester.tap(
        find.byKey(const ValueKey('favorite_tag_chip_big breasts')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SearchScreen), findsOneWidget);
      expect(fakeGalleryApi.lastSearchQuery, '"big breasts"');
    },
  );

  testWidgets('PublicUserScreen shows empty states when favorites and comments are empty',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    const profile = UserProfile(
      id: 88,
      username: 'quiet_reader',
      slug: 'quiet-reader',
      avatarUrl: '',
      dateJoined: 1700000000,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          userApiProvider.overrideWithValue(_FakeUserApi(profile)),
        ],
        child: const MaterialApp(
          home: PublicUserScreen(
            userId: 88,
            slug: 'quiet-reader',
            username: 'quiet_reader',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No public favorites yet'), findsOneWidget);
    expect(find.text('No recent comments yet'), findsOneWidget);
  });
}
