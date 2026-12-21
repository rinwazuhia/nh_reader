import 'package:dio/dio.dart';

class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final dynamic raw;

  const ApiException({
    this.statusCode,
    required this.message,
    this.raw,
  });

  factory ApiException.fromDioException(DioException error) {
    final status = error.response?.statusCode;
    final data = error.response?.data;
    String msg = error.message ?? 'Network error occurred';

    if (data is Map<String, dynamic>) {
      if (data['error'] is String && (data['error'] as String).isNotEmpty) {
        msg = data['error'] as String;
      } else if (data['detail'] is String &&
          (data['detail'] as String).isNotEmpty) {
        msg = data['detail'] as String;
      } else if (data['detail'] is List && (data['detail'] as List).isNotEmpty) {
        final first = (data['detail'] as List).first;
        if (first is Map && first['msg'] != null) {
          final loc = first['loc'];
          msg = loc is List
              ? '${loc.join('.')}: ${first['msg']}'
              : first['msg'].toString();
        }
      } else if (data['message'] is String) {
        msg = data['message'] as String;
      }
    } else if (data is String && data.isNotEmpty) {
      msg = data.length > 200 ? '${data.substring(0, 200)}...' : data;
    }

    if (status == 429) {
      msg = 'Rate limit exceeded (HTTP 429). Please wait a moment and try again.';
    } else if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      msg = 'Connection timed out. Check your internet connection.';
    } else if (error.type == DioExceptionType.connectionError) {
      msg = 'Unable to connect to nhentai.net.';
    }

    return ApiException(statusCode: status, message: msg, raw: data);
  }

  @override
  String toString() =>
      statusCode != null ? '[$statusCode] $message' : message;
}
