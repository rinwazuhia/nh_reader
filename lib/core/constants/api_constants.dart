class ApiConstants {
  ApiConstants._();

  static const String baseUrl = 'https://nhentai.net';
  static const String apiPrefix = '/api/v2';
  static const String userAgent = 'NhReader/1.0.0 (Flutter Mobile Client)';
  static const String apiKeysSettingsUrl =
      'https://nhentai.net/user/settings#apikeys';

  static const List<String> defaultImageServers = [
    'https://i1.nhentai.net',
    'https://i2.nhentai.net',
    'https://i3.nhentai.net',
    'https://i4.nhentai.net',
  ];

  static const List<String> defaultThumbServers = [
    'https://t1.nhentai.net',
    'https://t2.nhentai.net',
    'https://t3.nhentai.net',
    'https://t4.nhentai.net',
  ];

  static const List<String> tagTypes = [
    'tag',
    'artist',
    'character',
    'parody',
    'group',
    'language',
    'category',
  ];

  static const List<String> searchSorts = [
    'date',
    'popular',
    'popular-today',
    'popular-week',
    'popular-month',
  ];

  static const List<String> taggedSorts = [
    'date',
    'popular',
    'popular-today',
    'popular-week',
    'popular-month',
    'pending',
    'pending-age',
    'pending-votes',
  ];

  static const List<String> tagListSorts = [
    'popular',
    'name',
  ];

  static const List<String> flagCategories = [
    'csam',
    'doxxing',
    'threats',
    'spam',
    'other',
  ];
}
