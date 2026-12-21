import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/data/models/auth.dart';
import 'package:nh_reader/data/models/blacklist.dart';
import 'package:nh_reader/data/models/cdn_config.dart';
import 'package:nh_reader/data/models/comment.dart';
import 'package:nh_reader/data/models/gallery.dart';
import 'package:nh_reader/data/models/pagination.dart';
import 'package:nh_reader/data/models/tag.dart';
import 'package:nh_reader/data/models/user.dart';

void main() {
  test('Parses CdnConfig and AppConfig', () {
    final cdn = CdnConfig.fromJson({
      'image_servers': ['https://i1.nhentai.net', 'https://i2.nhentai.net'],
      'thumb_servers': ['https://t1.nhentai.net'],
    });
    expect(cdn.imageServers.length, 2);
    expect(cdn.thumbServers.first, 'https://t1.nhentai.net');

    final config = AppConfig.fromJson({
      'image_servers': ['https://i1.nhentai.net'],
      'thumb_servers': ['https://t1.nhentai.net'],
      'announcement': {
        'message': 'Maintenance notice',
        'links': [
          {'text': 'Read more', 'url': 'https://nhentai.net'}
        ],
      },
    });
    expect(config.announcement?.message, 'Maintenance notice');
    expect(config.announcement?.links.first.text, 'Read more');
  });

  test('Parses PaginatedResponse<GalleryListItem>', () {
    final page = PaginatedResponse.fromJson({
      'result': [
        {
          'id': 704533,
          'media_id': '4392202',
          'english_title': 'Sample Title',
          'japanese_title': null,
          'thumbnail': 'galleries/4392202/thumb.webp',
          'thumbnail_width': 250,
          'thumbnail_height': 353,
          'num_pages': 31,
          'num_favorites': 2,
          'tag_ids': [6346, 2937],
          'blacklisted': false,
        }
      ],
      'num_pages': 10,
      'per_page': 25,
      'total': 250,
    }, GalleryListItem.fromJson);

    expect(page.result.length, 1);
    expect(page.result.first.id, 704533);
    expect(page.result.first.thumbnail, 'galleries/4392202/thumb.webp');
    expect(page.total, 250);
  });

  test('Parses GalleryDetail with pages, tags, comments, related', () {
    final detail = GalleryDetail.fromJson({
      'id': 704533,
      'media_id': '4392202',
      'title': {
        'english': 'English Title',
        'japanese': '日本語タイトル',
        'pretty': 'Pretty Title',
      },
      'cover': {'path': 'galleries/4392202/cover.webp.webp', 'width': 350, 'height': 494},
      'thumbnail': {'path': 'galleries/4392202/thumb.webp', 'width': 250, 'height': 353},
      'scanlator': 'TeamX',
      'upload_date': 1700000000,
      'tags': [
        {
          'id': 33172,
          'type': 'category',
          'name': 'doujinshi',
          'slug': 'doujinshi',
          'url': '/category/doujinshi/',
          'count': 527207,
        }
      ],
      'num_pages': 1,
      'num_favorites': 10,
      'pages': [
        {
          'number': 1,
          'path': 'galleries/4392202/1.webp',
          'width': 1280,
          'height': 1807,
          'thumbnail': 'galleries/4392202/1t.webp',
          'thumbnail_width': 200,
          'thumbnail_height': 282,
        }
      ],
      'comments': [
        {
          'id': 99,
          'gallery_id': 704533,
          'poster': {
            'id': 1,
            'username': 'alice',
            'slug': 'alice',
            'avatar_url': 'avatars/1.png',
          },
          'post_date': 1700000100,
          'body': 'Nice release!',
        }
      ],
      'comment_count': 1,
      'is_favorited': true,
    });

    expect(detail.title.pretty, 'Pretty Title');
    expect(detail.cover.path, 'galleries/4392202/cover.webp.webp');
    expect(detail.pages.single.path, 'galleries/4392202/1.webp');
    expect(detail.comments?.single.poster.username, 'alice');
    expect(detail.isFavorited, isTrue);
  });

  test('Parses TagPaginatedResponse, Comment, UserMe, Blacklist, Token, Session', () {
    final tagResp = TagPaginatedResponse.fromJson({
      'result': [
        {
          'id': 1,
          'type': 'artist',
          'name': 'ankoman',
          'slug': 'ankoman',
          'url': '/artist/ankoman/',
          'count': 1108,
        }
      ],
      'num_pages': 5,
      'per_page': 25,
    });
    expect(tagResp.result.single.name, 'ankoman');

    final comment = CommentModel.fromJson({
      'id': 5,
      'gallery_id': 100,
      'poster': {
        'id': 2,
        'username': 'bob',
        'slug': 'bob',
        'avatar_url': '',
      },
      'post_date': 1700000000,
      'body': 'Great work here',
    });
    expect(comment.body, 'Great work here');

    final me = UserMe.fromJson({
      'id': 7,
      'username': 'reader',
      'slug': 'reader',
      'avatar_url': '',
      'email': 'reader@example.com',
    });
    expect(me.email, 'reader@example.com');

    final bl = BlacklistListResponse.fromJson({
      'tags': [
        {'id': 10, 'type': 'tag', 'name': 'gore', 'slug': 'gore', 'count': 500}
      ],
      'count': 1,
    });
    expect(bl.tags.single.name, 'gore');

    final tok = TokenResponse.fromJson({
      'access_token': 'acc',
      'refresh_token': 'ref',
      'user': {
        'id': 7,
        'username': 'reader',
        'slug': 'reader',
        'avatar_url': '',
      },
    });
    expect(tok.accessToken, 'acc');

    final sess = SessionListItem.fromJson({
      'id': 's1',
      'created_at': 1700000000,
      'expires_at': 1700100000,
      'current': true,
    });
    expect(sess.current, isTrue);
  });
}
