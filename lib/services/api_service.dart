import 'dart:async';

import 'package:dio/dio.dart';

import '../models/timetable_entry.dart';
import '../models/user_settings.dart';

/// User-facing fetch failure. The message is safe to show in a SnackBar.
class ApiException implements Exception {
  ApiException(this.message, {this.transient = false});
  final String message;

  /// True if a retry might succeed (timeout, network error, 5xx).
  final bool transient;

  @override
  String toString() => message;
}

class ApiService {
  ApiService({String? apiUrl})
      : _apiUrl = apiUrl ?? UserSettings.defaultApiUrl,
        _dio = Dio(_baseOptions);

  final String _apiUrl;
  final Dio _dio;

  static const _maxAttempts = 3;
  static const _baseBackoff = Duration(seconds: 1);

  static final _baseOptions = BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 30),
    headers: {'Accept-Encoding': 'gzip'},
  );

  Future<List<TimetableEntry>> fetchTimetable() async {
    Object? lastError;
    for (var attempt = 1; attempt <= _maxAttempts; attempt++) {
      try {
        return await _fetchOnce();
      } on ApiException catch (e) {
        lastError = e;
        if (!e.transient || attempt == _maxAttempts) rethrow;
      }
      // Exponential backoff: 1s, 2s.
      await Future<void>.delayed(_baseBackoff * (1 << (attempt - 1)));
    }
    // Unreachable, but the analyzer wants a return.
    throw lastError ?? ApiException('Unknown fetch failure');
  }

  Future<List<TimetableEntry>> _fetchOnce() async {
    try {
      final response = await _dio.get<List<dynamic>>(_apiUrl);
      final data = response.data;
      if (data == null) {
        throw ApiException('APU returned an empty timetable.');
      }
      return data
          .cast<Map<String, dynamic>>()
          .map(TimetableEntry.fromJson)
          .where((e) => e.intake.isNotEmpty && e.timeFromIso.isNotEmpty)
          .toList();
    } on DioException catch (e) {
      throw _translateDioError(e);
    } on FormatException catch (e) {
      throw ApiException('APU returned unexpected data: ${e.message}');
    } on TypeError {
      throw ApiException('APU response shape changed — please update the app.');
    }
  }

  ApiException _translateDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return ApiException(
          'APU server is slow to respond. Please try again.',
          transient: true,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          'Can\'t reach APU. Check your internet connection.',
          transient: true,
        );
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode ?? 0;
        if (status >= 500) {
          return ApiException(
            'APU server error ($status). Please try again later.',
            transient: true,
          );
        }
        return ApiException('Unexpected response from APU ($status).');
      case DioExceptionType.cancel:
        return ApiException('Request cancelled.');
      case DioExceptionType.badCertificate:
        return ApiException('Secure connection to APU failed.');
      case DioExceptionType.unknown:
        return ApiException(
          e.message ?? 'Network error while contacting APU.',
          transient: true,
        );
    }
  }
}
