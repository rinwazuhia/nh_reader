import 'user.dart';

class TokenResponse {
  final String accessToken;
  final String refreshToken;
  final UserInfo user;

  const TokenResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  factory TokenResponse.fromJson(Map<String, dynamic> json) {
    return TokenResponse(
      accessToken: json['access_token'] as String? ?? '',
      refreshToken: json['refresh_token'] as String? ?? '',
      user: UserInfo.fromJson(
        (json['user'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}

class SessionListItem {
  final String id;
  final int createdAt;
  final int expiresAt;
  final String? ipAddress;
  final String? userAgent;
  final bool current;

  const SessionListItem({
    required this.id,
    required this.createdAt,
    required this.expiresAt,
    this.ipAddress,
    this.userAgent,
    this.current = false,
  });

  factory SessionListItem.fromJson(Map<String, dynamic> json) {
    return SessionListItem(
      id: json['id']?.toString() ?? '',
      createdAt: (json['created_at'] as num?)?.toInt() ?? 0,
      expiresAt: (json['expires_at'] as num?)?.toInt() ?? 0,
      ipAddress: json['ip_address'] as String?,
      userAgent: json['user_agent'] as String?,
      current: json['current'] as bool? ?? false,
    );
  }
}
