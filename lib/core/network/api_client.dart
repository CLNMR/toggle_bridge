import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/api_constants.dart';
import '../errors/exceptions.dart';
import 'rate_limiter.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});

final rateLimiterProvider = Provider<RateLimiter>((ref) {
  return RateLimiter();
});

class ApiClient {
  late final Dio _dio;
  final RateLimiter _rateLimiter = RateLimiter();
  String? _apiToken;

  ApiClient() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'User-Agent': ApiConstants.userAgent,
      },
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        print('[DEBUG ApiClient] onRequest: ${options.method} ${options.uri}');
        // Wait for rate limiter
        await _rateLimiter.waitForSlot();

        // Add auth header if token is set
        if (_apiToken != null) {
          final authString = '$_apiToken:api_token';
          final credentials = base64Encode(utf8.encode(authString));
          options.headers['Authorization'] = 'Basic $credentials';
          print('[DEBUG ApiClient] Auth string format: [TOKEN]:api_token');
          print('[DEBUG ApiClient] Token length: ${_apiToken!.length}');
          print('[DEBUG ApiClient] Token first 8 chars: ${_apiToken!.substring(0, _apiToken!.length > 8 ? 8 : _apiToken!.length)}');
          print('[DEBUG ApiClient] Base64 credentials: $credentials');
          print('[DEBUG ApiClient] Full URL: ${options.uri}');
          print('[DEBUG ApiClient] Headers: ${options.headers}');
        } else {
          print('[DEBUG ApiClient] WARNING: No API token set!');
        }

        handler.next(options);
      },
      onResponse: (response, handler) {
        print('[DEBUG ApiClient] onResponse: ${response.statusCode} for ${response.requestOptions.uri}');
        print('[DEBUG ApiClient] Response data type: ${response.data.runtimeType}');
        _rateLimiter.recordRequest();
        _rateLimiter.updateFromHeaders(response.headers.map);
        _rateLimiter.recordSuccess();
        handler.next(response);
      },
      onError: (error, handler) {
        print('[DEBUG ApiClient] onError: ${error.type} - ${error.message}');
        print('[DEBUG ApiClient] Error response status: ${error.response?.statusCode}');
        print('[DEBUG ApiClient] Error response data: ${error.response?.data}');
        _rateLimiter.recordRequest();
        _rateLimiter.recordFailure();

        if (error.response != null) {
          _rateLimiter.updateFromHeaders(error.response!.headers.map);
        }

        handler.next(error);
      },
    ));
  }

  RateLimiter get rateLimiter => _rateLimiter;
  ApiStats get stats => _rateLimiter.stats;

  void setApiToken(String? token) {
    // Trim whitespace and validate
    final cleanToken = token?.trim();
    print('[DEBUG ApiClient] setApiToken() called');
    print('[DEBUG ApiClient] Original token length: ${token?.length ?? 0}');
    print('[DEBUG ApiClient] Cleaned token length: ${cleanToken?.length ?? 0}');
    if (token != null && cleanToken != null && token.length != cleanToken.length) {
      print('[DEBUG ApiClient] WARNING: Token had whitespace that was trimmed!');
    }
    _apiToken = cleanToken;
  }

  bool get hasToken => _apiToken != null && _apiToken!.isNotEmpty;

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.patch<T>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> delete<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.delete<T>(
        path,
        queryParameters: queryParameters,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  AppException _handleDioError(DioException e) {
    final statusCode = e.response?.statusCode;
    final responseData = e.response?.data;

    switch (statusCode) {
      case 401:
      case 403:
        return AuthException(
          message: 'Authentication failed. Please check your API token.',
          code: statusCode.toString(),
          originalError: e,
        );
      case 402:  // Toggl uses 402 for rate limiting (not 429)
      case 429:
        int? remaining;
        int? resetsIn;
        if (e.response?.headers != null) {
          remaining = int.tryParse(
            e.response!.headers.value(ApiConstants.quotaRemainingHeader) ?? '',
          );
          resetsIn = int.tryParse(
            e.response!.headers.value(ApiConstants.quotaResetsInHeader) ?? '',
          );
        }
        return RateLimitException(
          message: 'Rate limit exceeded. Please wait before making more requests.',
          remainingQuota: remaining,
          resetsInSeconds: resetsIn,
          code: '429',
          originalError: e,
        );
      case 400:
        String message = 'Invalid request';
        if (responseData is Map && responseData['message'] != null) {
          message = responseData['message'].toString();
        }
        return ValidationException(
          message: message,
          code: '400',
          originalError: e,
        );
      case 404:
        return const NetworkException(
          message: 'Resource not found',
          statusCode: 404,
          code: '404',
        );
      case 500:
      case 502:
      case 503:
        return NetworkException(
          message: 'Server error. Please try again later.',
          statusCode: statusCode,
          code: statusCode.toString(),
          originalError: e,
        );
      default:
        if (e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.sendTimeout) {
          return NetworkException(
            message: 'Connection timeout. Please check your internet connection.',
            code: 'timeout',
            originalError: e,
          );
        }
        if (e.type == DioExceptionType.connectionError) {
          return NetworkException(
            message: 'No internet connection. Changes will be synced when online.',
            code: 'no_connection',
            originalError: e,
          );
        }
        return NetworkException(
          message: e.message ?? 'An unexpected error occurred',
          statusCode: statusCode,
          code: statusCode?.toString(),
          originalError: e,
        );
    }
  }
}
