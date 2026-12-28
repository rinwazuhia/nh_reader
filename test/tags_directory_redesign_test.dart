import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/core/network/dio_client.dart';
import 'package:nh_reader/core/storage/auth_storage.dart';
import 'package:nh_reader/core/utils/tag_style.dart';
import 'package:nh_reader/data/api/community_api.dart';
import 'package:nh_reader/data/api/gallery_api.dart';
import 'package:nh_reader/data/api/tag_api.dart';
import 'package:nh_reader/data/models/community.dart';
import 'package:nh_reader/data/models/gallery.dart';
import 'package:nh_reader/data/models/pagination.dart';
import 'package:nh_reader/data/models/tag.dart';
import 'package:nh_reader/presentation/screens/community/taxonomy_detail_screen.dart';
import 'package:nh_reader/presentation/screens/tag_detail_screen.dart';
import 'package:nh_reader/presentation/screens/tags_screen.dart';
import 'package:nh_reader/providers/core_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTagApi extends TagApi {
  final List<(String type, String sort, int page)> listCalls = [];
  final TagModel detail;
  final Map<String, TagPaginatedResponse Function(int page)> responder;

  _FakeTagApi({
    required this.detail,
    required this.responder,
  }) : super(DioClient(authStorage: AuthStorage()));

  @override
  Future<TagPaginatedResponse> getTagsByType(
    String tagType, {
    String sort = 'popular',
    int page = 1,
    int perPage = 25,
  }) async {
    listCalls.add((tagType, sort, page));
    final fn = responder[sort] ?? responder['popular']!;
    return fn(page);
  }

  @override
  Future<TagModel> getTagBySlug(String tagType, String slug) async => detail;
}

class _FakeGalleryApi extends GalleryApi {
  final List<(int tagId, String sort, int page)> taggedCalls = [];

  _FakeGalleryApi() : super(DioClient(authStorage: AuthStorage()));

  @override
  Future<PaginatedResponse<GalleryListItem>> getGalleriesByTag({
    required int tagId,
    String sort = 'date',
    int page = 1,
    int perPage = 25,
  }) async {
    taggedCalls.add((tagId, sort, page));
    return PaginatedResponse(
      result: [
        GalleryListItem(
          id: 9001,
          mediaId: '999001',
          englishTitle: 'Tagged Sample ($sort)',
          thumbnail: '',
          thumbnailWidth: 250,
          thumbnailHeight: 350,
          numPages: 28,
          numFavorites: 45,
          tagIds: const [12227],
          blacklisted: false,
          suggestion: sort.startsWith('pending')
              ? const GallerySuggestionRef(
                  id: 'gts-1',
                  score: 3,
                  voterCount: 5,
                  myVote: 1,
                )
              : null,
        ),
      ],
      numPages: 4,
      perPage: 25,
      total: 82,
    );
  }
}

class _FakeCommunityApi extends CommunityApi {
  String? lastTaxonomyDetailId;

  _FakeCommunityApi() : super(DioClient(authStorage: AuthStorage()));

  @override
  Future<TaxonomySuggestion> getTaxonomyDetail(String suggestionId) async {
    lastTaxonomyDetailId = suggestionId;
    return TaxonomySuggestion(
      id: suggestionId,
      action: 'describe',
      status: 'pending',
      score: 2,
      voterCount: 2,
      proposer: const TaxonomySuggestionProposer(id: 1, username: 'alice'),
      proposerNote: 'Adds a concise description.',
      createdAt: '2026-12-01T00:00:00Z',
      newDescription: 'Sample proposed description',
    );
  }

  @override
  Future<TaxonomyCommentListResponse> getTaxonomyComments(
    String suggestionId, {
    int page = 1,
  }) async {
    return const TaxonomyCommentListResponse(
      result: [],
      hasMore: false,
      numPages: 1,
      total: 0,
    );
  }

  @override
  Future<TaxonomyExampleListResponse> getTaxonomyExamples(
    String suggestionId, {
    int page = 1,
  }) async {
    return const TaxonomyExampleListResponse(
      result: [],
      hasMore: false,
      numPages: 1,
      total: 0,
    );
  }
}

TagModel _dummyDetail() => const TagModel(
      id: 74016,
      type: 'artist',
      name: 'ankoman',
      slug: 'ankoman',
      url: '/artist/ankoman/',
      count: 1116,
      description: 'Prolific artist description.',
      isCommunity: true,
      pendingDescribeId: '9fe7e0c8-1c93-4945-bf5e-a611f17bb44b',
      links: [
        TagLink(
          service: 'twitter',
          label: 'Twitter',
          url: 'https://x.com/ankoman_example',
          handle: '@ankoman_example',
        ),
        TagLink(
          service: 'pixiv',
          label: '@pixiv_user',
          url: 'https://www.pixiv.net/users/123',
          handle: '@pixiv_user',
        ),
      ],
    );

void main() {
  group('TagPaginatedResponse.alphabet parsing', () {
    test('parses ranges and nulls and computes jump/active helpers', () {
      final resp = TagPaginatedResponse.fromJson({
        'result': [
          {
            'id': 1,
            'type': 'tag',
            'name': 'alpha',
            'slug': 'alpha',
            'url': '/tag/alpha/',
            'count': 12,
          },
        ],
        'num_pages': 41,
        'per_page': 120,
        'total': 4836,
        'alphabet': {
          '#': [1, 1],
          'A': [1, 3],
          'M': [19, 23],
          'Q': null,
        },
      });

      expect(resp.total, 4836);
      expect(resp.firstPageForLetter('#'), 1);
      expect(resp.firstPageForLetter('M'), 19);
      expect(resp.firstPageForLetter('Q'), isNull);
      expect(resp.firstPageForLetter('Z'), isNull);

      expect(resp.letterContainsPage('A', 1), isTrue);
      expect(resp.letterContainsPage('A', 3), isTrue);
      expect(resp.letterContainsPage('A', 4), isFalse);
      expect(resp.letterContainsPage('M', 21), isTrue);
      expect(resp.letterContainsPage('Q', 1), isFalse);
    });
  });

  group('tagLinkVisual & formatTagLinkLabel', () {
    test('maps known services, provides fallback, and avoids duplicate handle', () {
      expect(tagLinkVisual('pixiv').label, 'Pixiv');
      expect(tagLinkVisual('twitter').label, 'X / Twitter');
      expect(tagLinkVisual('fanbox').label, 'FANBOX');
      expect(tagLinkVisual('customsite').label, 'Customsite');

      expect(
        formatTagLinkLabel(
          const TagLink(
            service: 'twitter',
            label: 'Twitter',
            url: 'https://x.com/demo',
            handle: '@demo',
          ),
        ),
        'Twitter (@demo)',
      );
      expect(
        formatTagLinkLabel(
          const TagLink(
            service: 'pixiv',
            label: '@demo',
            url: 'https://pixiv.net/users/1',
            handle: '@demo',
          ),
        ),
        '@demo',
      );
    });
  });

  testWidgets(
    'TagsScreen displays community badge, link count, total, and A-Z jump bar',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final fakeTagApi = _FakeTagApi(
        detail: _dummyDetail(),
        responder: {
          'popular': (page) => const TagPaginatedResponse(
                result: [
                  TagModel(
                    id: 101,
                    type: 'tag',
                    name: 'community tag',
                    slug: 'community-tag',
                    url: '/tag/community-tag/',
                    count: 1540,
                    description: 'Added by community.',
                    isCommunity: true,
                    links: [
                      TagLink(
                        service: 'pixiv',
                        label: 'Pixiv',
                        url: 'https://pixiv.net',
                        handle: '@p',
                      ),
                    ],
                  ),
                ],
                numPages: 3,
                perPage: 40,
                total: 4836,
              ),
          'name': (page) => TagPaginatedResponse(
                result: [
                  TagModel(
                    id: 200 + page,
                    type: 'tag',
                    name: page == 19 ? 'magic' : 'alpha',
                    slug: page == 19 ? 'magic' : 'alpha',
                    url: '/tag/x/',
                    count: 42,
                  ),
                ],
                numPages: 41,
                perPage: 40,
                total: 4836,
                alphabet: const {
                  'A': [1, 3],
                  'M': [19, 23],
                  'Q': null,
                },
              ),
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            tagApiProvider.overrideWithValue(fakeTagApi),
          ],
          child: const MaterialApp(home: TagsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('4,836 tags'), findsOneWidget);
      expect(find.text('community tag'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('tag_community_badge_101')),
        findsOneWidget,
      );
      expect(find.text('1.5K'), findsOneWidget);
      expect(find.byKey(const Key('tags_alphabet_bar')), findsNothing);

      // Switch to A-Z sort.
      await tester.tap(find.byKey(const Key('tags_sort_name')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tags_alphabet_bar')), findsOneWidget);
      expect(find.text('alpha'), findsOneWidget);

      // Tapping disabled letter Q does nothing.
      final callsBeforeQ = fakeTagApi.listCalls.length;
      await tester.tap(find.byKey(const ValueKey('alphabet_letter_Q')));
      await tester.pumpAndSettle();
      expect(fakeTagApi.listCalls.length, callsBeforeQ);

      // Tapping letter M jumps to page 19.
      await tester.tap(find.byKey(const ValueKey('alphabet_letter_M')));
      await tester.pumpAndSettle();

      expect(fakeTagApi.listCalls.last, ('tag', 'name', 19));
      expect(find.text('magic'), findsOneWidget);
    },
  );

  testWidgets(
    'TagDetailScreen renders rich header, links, pending describe link, and pending sort cards',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final detail = _dummyDetail();
      final fakeTagApi = _FakeTagApi(
        detail: detail,
        responder: {
          'popular': (_) => const TagPaginatedResponse(
                result: [],
                numPages: 1,
                perPage: 40,
              ),
        },
      );
      final fakeGalleryApi = _FakeGalleryApi();
      final fakeCommunityApi = _FakeCommunityApi();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            tagApiProvider.overrideWithValue(fakeTagApi),
            galleryApiProvider.overrideWithValue(fakeGalleryApi),
            communityApiProvider.overrideWithValue(fakeCommunityApi),
          ],
          child: const MaterialApp(
            home: TagDetailScreen(
              tagId: 74016,
              tagType: 'artist',
              tagSlug: 'ankoman',
              initialName: 'ankoman',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tag_detail_total_badge')), findsOneWidget);
      expect(find.text('82 galleries'), findsOneWidget);
      expect(
        find.byKey(const Key('tag_detail_community_badge')),
        findsOneWidget,
      );
      expect(find.text('Prolific artist description.'), findsOneWidget);
      expect(find.text('Twitter (@ankoman_example)'), findsOneWidget);
      expect(find.text('@pixiv_user'), findsOneWidget);
      expect(
        find.byKey(const Key('tag_detail_pending_describe')),
        findsOneWidget,
      );

      // Switch to Pending sort chip and verify GalleryCard shows suggestion strip.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('tag_detail_sort_pending')),
        120,
        scrollable: find.byType(Scrollable).at(1),
      );
      await tester.tap(find.byKey(const ValueKey('tag_detail_sort_pending')));
      await tester.pumpAndSettle();

      expect(fakeGalleryApi.taggedCalls.last, (74016, 'pending', 1));
      expect(
        find.byKey(const ValueKey('gallery_suggestion_9001')),
        findsOneWidget,
      );
      expect(find.text('+3 (5)'), findsOneWidget);

      // Tap pending description proposal banner -> opens TaxonomyDetailScreen.
      await tester.tap(find.byKey(const Key('tag_detail_pending_describe')));
      await tester.pumpAndSettle();

      expect(find.byType(TaxonomyDetailScreen), findsOneWidget);
      expect(
        fakeCommunityApi.lastTaxonomyDetailId,
        '9fe7e0c8-1c93-4945-bf5e-a611f17bb44b',
      );
    },
  );
}
