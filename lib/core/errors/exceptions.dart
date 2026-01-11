class AppException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  const AppException({
    required this.message,
    this.code,
    this.originalError,
  });

  @override
  String toString() => 'AppException: $message (code: $code)';
}

class NetworkException extends AppException {
  final int? statusCode;

  const NetworkException({
    required super.message,
    this.statusCode,
    super.code,
    super.originalError,
  });
}

class AuthException extends AppException {
  const AuthException({
    required super.message,
    super.code,
    super.originalError,
  });
}

class RateLimitException extends AppException {
  final int? remainingQuota;
  final int? resetsInSeconds;

  const RateLimitException({
    required super.message,
    this.remainingQuota,
    this.resetsInSeconds,
    super.code,
    super.originalError,
  });
}

class CacheException extends AppException {
  const CacheException({
    required super.message,
    super.code,
    super.originalError,
  });
}

class ValidationException extends AppException {
  final Map<String, String>? fieldErrors;

  const ValidationException({
    required super.message,
    this.fieldErrors,
    super.code,
    super.originalError,
  });
}

class SyncException extends AppException {
  final String? operationId;

  const SyncException({
    required super.message,
    this.operationId,
    super.code,
    super.originalError,
  });
}
