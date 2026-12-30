import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/core/network/cdn_manager.dart';

void main() {
  test('CdnManager resolves thumb, image, avatar, and mirror candidates', () {
    final cdn = CdnManager(
      imageServers: ['https://i1.nhentai.net/', 'https://i2.nhentai.net'],
      thumbServers: ['https://t1.nhentai.net/', 'https://t2.nhentai.net'],
    );
    cdn.updateServers(
      imageServers: ['https://i1.nhentai.net/', 'https://i2.nhentai.net'],
      thumbServers: ['https://t1.nhentai.net/', 'https://t2.nhentai.net'],
    );

    expect(
      cdn.thumbUrl('/galleries/4392202/cover.webp.webp'),
      'https://t1.nhentai.net/galleries/4392202/cover.webp.webp',
    );
    expect(
      cdn.imageUrl('galleries/4392202/1.webp', serverIndex: 1),
      'https://i2.nhentai.net/galleries/4392202/1.webp',
    );
    expect(
      cdn.thumbCandidates('galleries/1/thumb.webp', preferredIndex: 1),
      [
        'https://t2.nhentai.net/galleries/1/thumb.webp',
        'https://t1.nhentai.net/galleries/1/thumb.webp',
      ],
    );
    expect(
      cdn.avatarUrl('https://cdn.example.com/a.png'),
      'https://cdn.example.com/a.png',
    );
    expect(
      cdn.avatarUrl('/avatars/123.png'),
      'https://i1.nhentai.net/avatars/123.png',
    );
    expect(
      cdn.avatarUrl('avatars/4690010.png?_=2d70a5aa4b40ba34'),
      'https://i1.nhentai.net/avatars/4690010.png?_=2d70a5aa4b40ba34',
    );
    expect(
      cdn.avatarUrl('//i1.nhentai.net/avatars/1.png'),
      'https://i1.nhentai.net/avatars/1.png',
    );
    expect(
      cdn.avatarCandidates('/avatars/123.png', preferredIndex: 1),
      [
        'https://i2.nhentai.net/avatars/123.png',
        'https://i1.nhentai.net/avatars/123.png',
      ],
    );
  });
}
