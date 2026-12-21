import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nh_reader/app.dart';
import 'package:nh_reader/core/network/dio_client.dart';
import 'package:nh_reader/core/storage/auth_storage.dart';
import 'package:nh_reader/data/api/gallery_api.dart';
import 'package:nh_reader/data/api/tag_api.dart';
import 'package:nh_reader/data/models/cdn_config.dart';
import 'package:nh_reader/data/models/gallery.dart';
import 'package:nh_reader/data/models/pagination.dart';
import 'package:nh_reader/data/models/tag.dart';
import 'package:nh_reader/providers/core_providers.dart';
import 'package:nh_reader/providers/gallery_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeGalleryApi extends GalleryApi {
  _FakeGalleryApi() : super(DioClient(authStorage: AuthStorage()));

  @override
  Future<PaginatedResponse<GalleryListItem>> getGalleries({
    int page = 1,
    int perPage = 25,
  }) async {
    return const PaginatedResponse<GalleryListItem>(
      result: [],
      numPages: 1,
      perPage: 25,
      total: 0,
    );
  }
}

class _FakeTagApi extends TagApi {
  _FakeTagApi() : super(DioClient(authStorage: AuthStorage()));

  @override
  Future<TagPaginatedResponse> getTagsByType(
    String tagType, {
    String sort = 'popular',
    int page = 1,
    int perPage = 25,
  }) async {
    return const TagPaginatedResponse(
      result: [],
      numPages: 1,
      perPage: 25,
      total: 0,
    );
  }
}

void main() {
  testWidgets('App renders 5 navigation tabs cleanly', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          galleryApiProvider.overrideWithValue(_FakeGalleryApi()),
          tagApiProvider.overrideWithValue(_FakeTagApi()),
          appConfigProvider.overrideWith(
            (ref) async => const AppConfig(
              imageServers: ['https://i1.nhentai.net'],
              thumbServers: ['https://t1.nhentai.net'],
            ),
          ),
          popularGalleriesProvider.overrideWith(
            (ref) async => const <GalleryListItem>[],
          ),
        ],
        child: const NhReaderApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Explore'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Tags'), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);
  });
}
