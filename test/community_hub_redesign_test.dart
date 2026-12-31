import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/core/network/dio_client.dart';
import 'package:nh_reader/core/storage/auth_storage.dart';
import 'package:nh_reader/core/utils/formatters.dart';
import 'package:nh_reader/data/api/community_api.dart';
import 'package:nh_reader/data/models/community.dart';
import 'package:nh_reader/data/models/gallery.dart';
import 'package:nh_reader/data/models/tag.dart';
import 'package:nh_reader/presentation/screens/community/community_screen.dart';
import 'package:nh_reader/presentation/screens/community/taxonomy_detail_screen.dart';
import 'package:nh_reader/providers/core_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCommunityApi extends CommunityApi {
  final List<String?> backlogActions = [];
  final List<int> backlogPages = [];
  final List<(bool resolved, String tier, String status, String? action, int page)>
      taxonomyCalls = [];

  _FakeCommunityApi() : super(DioClient(authStorage: AuthStorage()));

  @override
  Future<BacklogListResponse> getGtsBacklog({
    int page = 1,
    int perPage = 20,
    int? tagId,
    String? action,
    String sortBy = 'starvation',
    String sort = 'asc',
  }) async {
    backlogActions.add(action);
    backlogPages.add(page);
    return BacklogListResponse(
      result: [
        BacklogRow(
          suggestion: SuggestionModel(
            id: 'bl-$page',
            galleryId: 653306,
            tag: const SuggestionTag(
              id: 15959,
              type: 'tag',
              name: 'abortion',
              slug: 'abortion',
              url: '/tag/abortion/',
              description: 'Depiction of pregnancy termination.',
            ),
            action: action ?? 'remove',
            status: 'pending',
            score: -5,
            voterCount: 12,
            proposer: const SuggestionProposer(
              id: 11,
              username: 'proposer_one',
              slug: 'proposer-one',
            ),
            createdAt: '2026-12-01T00:00:00Z',
          ),
          gallery: BacklogGallery(
            id: 653306,
            mediaId: '3962987',
            thumbnail: '',
            thumbnailWidth: 250,
            thumbnailHeight: 350,
            englishTitle: 'Backlog Gallery Page $page',
            numPages: 119,
            numFavorites: 4200,
            uploadDate: 1700000000,
            ageDays: 210,
            tags: [
              TagModel(
                id: 1,
                type: 'tag',
                name: 'incest',
                slug: 'incest',
                url: '/tag/incest/',
                count: 50000,
              ),
            ],
          ),
        ),
      ],
      hasMore: page < 3,
      numPages: 3,
      total: 42,
    );
  }

  @override
  Future<NewTagIndexResponse> getNewTags({int limit = 25}) async {
    return const NewTagIndexResponse(
      result: [
        NewTagIndexEntry(
          tag: TagModel(
            id: 171185,
            type: 'tag',
            name: 'succubus',
            slug: 'succubus',
            url: '/tag/succubus/',
            count: 17,
            description: 'A female demon with magical powers.',
            isCommunity: true,
          ),
          createdAt: 1796005103,
          pendingGtsCount: 211,
        ),
      ],
    );
  }

  @override
  Future<TaxonomySuggestionStats> getTaxonomyStats() async {
    return TaxonomySuggestionStats(
      pending: 3907,
      acceptedTotal: 1200,
      rejectedTotal: 450,
      withdrawnTotal: 80,
      accepted30d: 140,
      accepted7d: 32,
      created30d: 55,
      renamed30d: 20,
      merged30d: 40,
      described30d: 25,
      trendingCount: 18,
      activeCount: 120,
      declinedCount: 9,
      heldCount: 4,
      recentAccepted: [
        TaxonomySuggestion(
          id: 'recent-acc-1',
          action: 'rename',
          status: 'accepted',
          score: 12,
          voterCount: 14,
          proposer: const TaxonomySuggestionProposer(id: 2, username: 'mod'),
          createdAt: '2026-12-20T00:00:00Z',
          targetTag: const TaxonomySuggestionTag(
            id: 10,
            type: 'tag',
            name: 'old name',
            slug: 'old-name',
          ),
          newName: 'new name',
        ),
      ],
    );
  }

  TaxonomySuggestion _sampleProposal(String id, {bool resolved = false}) {
    return TaxonomySuggestion(
      id: id,
      action: 'describe',
      status: resolved ? 'rejected' : 'pending',
      score: 45,
      voterCount: 60,
      proposer: const TaxonomySuggestionProposer(
        id: 10,
        username: 'iwutem4s',
        slug: 'iwutem4s',
      ),
      proposerNote: 'Clear concise definition.',
      createdAt: '2026-12-01T00:00:00Z',
      editedAt: '2026-12-05T00:00:00Z',
      resolvedAt: resolved ? '2026-12-27T04:47:10Z' : null,
      resolvedVia: resolved ? 'review' : null,
      resolver: resolved
          ? const TaxonomySuggestionProposer(id: 99, username: 'staff_mod')
          : null,
      resolutionNote: resolved ? 'Needs clearer wording.' : null,
      targetTag: const TaxonomySuggestionTag(
        id: 159421,
        type: 'tag',
        name: 'sample tag',
        slug: 'sample-tag',
        count: 72,
      ),
      newDescription: 'Proposed tag description text.',
      tier: resolved ? null : 'active',
      commentCount: 2,
      exampleCount: 1,
      recentComments: const [
        TaxonomyComment(
          id: 'rc-1',
          body: 'Looks accurate to me.',
          author: TaxonomyCommentAuthor(
            id: 7,
            username: 'reviewer_a',
            slug: 'reviewer-a',
            roles: ['taxonomy_mod_trial'],
          ),
          createdAt: '2026-12-20T00:00:00Z',
        ),
      ],
      review: TaxonomyReviewSummary(
        approvals: resolved ? 0 : 2,
        rejections: resolved ? 3 : 0,
        quorum: 3,
        held: false,
      ),
      reviews: const [
        TaxonomyReview(
          reviewer: TaxonomySuggestionProposer(
            id: 50,
            username: 'archwizard',
            slug: 'archwizard',
          ),
          verdict: 'approve',
          note: 'Concise and factual.',
          counted: true,
          createdAt: '2026-12-22T00:00:00Z',
        ),
      ],
    );
  }

  @override
  Future<TaxonomySuggestionListResponse> getTaxonomySuggestions({
    String tier = 'all',
    int page = 1,
    int perPage = 30,
    String? q,
    int? targetTagId,
    String? action,
    String? tagType,
    String? discussion,
    String? edited,
    String? review,
    String? held,
    String? examples,
    String sortBy = 'score',
    String sort = 'desc',
  }) async {
    taxonomyCalls.add((false, tier, 'all', action, page));
    return TaxonomySuggestionListResponse(
      result: [_sampleProposal('tax-open-$page')],
      hasMore: page < 5,
      numPages: 5,
      total: 120,
    );
  }

  @override
  Future<TaxonomySuggestionListResponse> getResolvedTaxonomy({
    String status = 'all',
    int page = 1,
    int perPage = 25,
    String? q,
    String? action,
    String? tagType,
    String? discussion,
    String? edited,
    String? review,
    String? examples,
    String sortBy = 'resolved_at',
    String sort = 'desc',
  }) async {
    taxonomyCalls.add((true, 'all', status, action, page));
    return TaxonomySuggestionListResponse(
      result: [_sampleProposal('tax-res-$page', resolved: true)],
      hasMore: false,
      numPages: 1,
      total: 1,
    );
  }

  @override
  Future<TaxonomySuggestion> getTaxonomyDetail(String suggestionId) async {
    return _sampleProposal(suggestionId, resolved: true);
  }

  @override
  Future<TaxonomyCommentListResponse> getTaxonomyComments(
    String suggestionId, {
    int page = 1,
  }) async {
    return const TaxonomyCommentListResponse(
      result: [
        TaxonomyComment(
          id: 'c-1',
          body: 'See related proposal for context.',
          author: TaxonomyCommentAuthor(
            id: 21,
            username: 'mod_alpha',
            slug: 'mod-alpha',
            isStaff: true,
            roles: ['taxonomy_mod_trial'],
          ),
          createdAt: '2026-12-21T00:00:00Z',
          linkPreviews: [
            TaxonomyLinkPreview(
              matched: 'https://nhentai.net/taxonomy/abc/',
              kind: 'taxonomy',
              suggestionId: 'linked-123',
              suggestionTitle: 'RENAME: linked tag',
            ),
          ],
        ),
      ],
      hasMore: false,
      numPages: 1,
      total: 1,
    );
  }

  @override
  Future<TaxonomyExampleListResponse> getTaxonomyExamples(
    String suggestionId, {
    int page = 1,
  }) async {
    return const TaxonomyExampleListResponse(
      result: [
        TaxonomyExample(
          gallery: GalleryListItem(
            id: 452249,
            mediaId: '2532725',
            englishTitle: 'Example Gallery Item',
            thumbnail: '',
            thumbnailWidth: 250,
            thumbnailHeight: 354,
            numPages: 11,
            numFavorites: 10025,
            tagIds: [],
            blacklisted: false,
          ),
          pages: [
            PageInfo(
              number: 1,
              path: '',
              width: 1280,
              height: 1816,
              thumbnail: '',
              thumbnailWidth: 200,
              thumbnailHeight: 284,
            ),
          ],
          note: 'Clear visual example on page 1',
          addedBy: TaxonomySuggestionProposer(id: 3, username: 'helper'),
          createdAt: '2026-12-10T00:00:00Z',
        ),
      ],
      numPages: 1,
      total: 1,
      hasMore: false,
    );
  }

  @override
  Future<List<TaxonomyEditEntry>> getTaxonomyEdits(String suggestionId) async {
    return const [
      TaxonomyEditEntry(
        id: 'edit-1',
        createdAt: '2026-12-05T00:00:00Z',
        summary: 'Shortened description wording',
        editor: TaxonomySuggestionProposer(id: 50, username: 'archwizard'),
        changes: [
          TaxonomyEditChange(
            field: 'new_description',
            oldValue: 'Old text',
            newValue: 'Proposed tag description text.',
          ),
        ],
      ),
    ];
  }
}

void main() {
  group('Community model parsing & ISO formatters', () {
    test('Formatters.relativeIsoTime handles valid and invalid strings', () {
      final now = DateTime.utc(2026, 12, 30, 12, 0);
      expect(Formatters.relativeIsoTime('2026-12-30T10:00:00Z', now: now), '2h ago');
      expect(Formatters.relativeIsoTime('2026-12-25T12:00:00Z', now: now), '5d ago');
      expect(Formatters.relativeIsoTime('invalid'), '-');
      expect(Formatters.relativeIsoTime(null), '-');
    });

    test('parses live-shaped TaxonomySuggestion, Stats, Example, and EditEntry', () {
      final sug = TaxonomySuggestion.fromJson({
        'id': '81612093-7cf6-4022-a730-58d6883f9627',
        'action': 'link',
        'status': 'pending',
        'score': 20,
        'voter_count': 19,
        'proposer': {
          'id': 8334919,
          'username': 'TempBurn',
          'slug': 'tempburn',
          'avatar_url': 'avatars/yomi.png',
        },
        'created_at': '2026-10-23T19:50:39Z',
        'edited_at': '2026-11-06T22:36:28Z',
        'target_tag': {
          'id': 167568,
          'type': 'artist',
          'name': 'yabachorogi',
          'slug': 'yabachorogi',
          'count': 3,
        },
        'link': {
          'service': 'twitter',
          'label': 'X',
          'url': 'https://x.com/yabachorogi',
          'handle': '@yabachorogi',
        },
        'link_op': 'add',
        'tier': 'active',
        'tier_page': 1,
        'comment_count': 1,
        'recent_comments': [
          {
            'id': 'c-1',
            'body': 'Related link',
            'author': {
              'id': 1,
              'username': 'mod',
              'slug': 'mod',
              'is_staff': false,
              'is_superuser': false,
              'roles': ['taxonomy_mod_trial'],
            },
            'created_at': '2026-12-05T01:13:25Z',
            'can_delete': false,
            'link_previews': [],
          },
        ],
        'review': {
          'approvals': 1,
          'rejections': 0,
          'quorum': 3,
          'held': false,
        },
        'reviews': [
          {
            'reviewer': {'id': 2, 'username': 'rev', 'slug': 'rev'},
            'verdict': 'approve',
            'counted': true,
            'created_at': '2026-11-06T18:45:29Z',
          },
        ],
      });

      expect(sug.link?.service, 'twitter');
      expect(sug.linkOp, 'add');
      expect(sug.tierPage, 1);
      expect(sug.recentComments.single.author.roles, ['taxonomy_mod_trial']);
      expect(sug.review?.approvals, 1);
      expect(sug.review?.quorum, 3);
      expect(sug.reviews.single.counted, isTrue);

      final stats = TaxonomySuggestionStats.fromJson({
        'pending': 3907,
        'accepted_total': 1000,
        'rejected_total': 200,
        'withdrawn_total': 40,
        'accepted_30d': 100,
        'accepted_7d': 25,
        'created_30d': 30,
        'renamed_30d': 10,
        'merged_30d': 40,
        'described_30d': 20,
        'trending_count': 5,
        'active_count': 90,
        'declined_count': 12,
        'held_count': 2,
        'recent_accepted': [],
      });
      expect(stats.withdrawnTotal, 40);
      expect(stats.heldCount, 2);
      expect(stats.merged30d, 40);

      final edit = TaxonomyEditEntry.fromJson({
        'id': 'e1',
        'created_at': '2026-11-08T16:15:20Z',
        'summary': 'Trim wording',
        'changes': [
          {'field': 'new_description', 'old_value': 'A', 'new_value': 'B'},
        ],
        'editor': {'id': 7, 'username': 'editor'},
      });
      expect(edit.changes.single.oldValue, 'A');
      expect(edit.changes.single.newValue, 'B');
    });
  });

  testWidgets(
    'CommunityScreen renders redesigned Backlog, New Tags, and Taxonomy tabs with filters and pagination',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeApi = _FakeCommunityApi();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            communityApiProvider.overrideWithValue(fakeApi),
          ],
          child: const MaterialApp(home: CommunityScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // GTS Backlog tab.
      expect(find.byKey(const ValueKey('backlog_card_bl-1')), findsOneWidget);
      expect(find.text('119p • ♥ 4.2K • 210d old'), findsOneWidget);
      await tester.tap(find.byKey(const Key('backlog_action_add')));
      await tester.pumpAndSettle();
      expect(fakeApi.backlogActions.last, 'add');

      // New Tags tab.
      await tester.tap(find.text('New Tags'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('new_tag_card_171185')), findsOneWidget);
      expect(find.text('17 galleries'), findsOneWidget);
      expect(find.text('211 pending GTS'), findsOneWidget);

      // Taxonomy tab.
      await tester.tap(find.text('Taxonomy'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('taxonomy_stats_card')), findsOneWidget);
      expect(find.text('3,907'), findsOneWidget);
      expect(find.byKey(const ValueKey('taxonomy_card_tax-open-1')), findsOneWidget);
      expect(find.text('Review quorum: 2/3 approved'), findsOneWidget);
      expect(find.text('Looks accurate to me.'), findsOneWidget);

      // Expand stats card to reveal 30d breakdown & recent accepted.
      await tester.tap(find.byKey(const Key('taxonomy_stats_card')));
      await tester.pumpAndSettle();
      expect(find.text('Created 30d: 55'), findsOneWidget);
      expect(find.text('Recently Accepted'), findsOneWidget);

      // Switch to Resolved.
      await tester.tap(find.byKey(const Key('taxonomy_mode_resolved')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('taxonomy_card_tax-res-1')), findsOneWidget);
      expect(fakeApi.taxonomyCalls.last.$1, isTrue);

      // Switch back to Open, apply Advanced Filter (RENAME).
      await tester.tap(find.byKey(const Key('taxonomy_mode_open')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('taxonomy_filter_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('RENAME'));
      await tester.ensureVisible(find.byKey(const Key('taxonomy_filter_apply')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('taxonomy_filter_apply')));
      await tester.pumpAndSettle();
      expect(fakeApi.taxonomyCalls.last.$4, 'rename');
    },
  );

  testWidgets(
    'TaxonomyDetailScreen renders resolution, reviews, examples with page strip, edits, and rich comments',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeApi = _FakeCommunityApi();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            communityApiProvider.overrideWithValue(fakeApi),
          ],
          child: const MaterialApp(
            home: TaxonomyDetailScreen(suggestionId: 'detail-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('taxonomy_resolution_card')), findsOneWidget);
      expect(find.text('Resolved by staff_mod'), findsOneWidget);
      expect(find.byKey(const Key('taxonomy_reviews_section')), findsOneWidget);
      expect(find.text('archwizard'), findsOneWidget);

      final scroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('taxonomy_example_452249')),
        200,
        scrollable: scroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('Example Gallery Item'), findsOneWidget);
      expect(find.text('p1'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('taxonomy_edits_section')),
        200,
        scrollable: scroll,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit History (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Shortened description wording'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('taxonomy_comment_c-1')),
        250,
        scrollable: scroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('mod_alpha'), findsOneWidget);
      expect(find.byKey(const Key('role_badge_staff')), findsOneWidget);
      expect(find.text('RENAME: linked tag'), findsOneWidget);
    },
  );
}
