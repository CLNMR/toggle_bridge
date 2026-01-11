import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String message;
  final String? code;

  const Failure({required this.message, this.code});

  @override
  List<Object?> get props => [message, code];
}

class NetworkFailure extends Failure {
  final int? statusCode;

  const NetworkFailure({
    required super.message,
    this.statusCode,
    super.code,
  });

  @override
  List<Object?> get props => [message, code, statusCode];
}

class AuthFailure extends Failure {
  const AuthFailure({required super.message, super.code});
}

class RateLimitFailure extends Failure {
  final int? remainingQuota;
  final int? resetsInSeconds;

  const RateLimitFailure({
    required super.message,
    this.remainingQuota,
    this.resetsInSeconds,
    super.code,
  });

  @override
  List<Object?> get props => [message, code, remainingQuota, resetsInSeconds];
}

class CacheFailure extends Failure {
  const CacheFailure({required super.message, super.code});
}

class ValidationFailure extends Failure {
  final Map<String, String>? fieldErrors;

  const ValidationFailure({
    required super.message,
    this.fieldErrors,
    super.code,
  });

  @override
  List<Object?> get props => [message, code, fieldErrors];
}

class SyncFailure extends Failure {
  final String? operationId;

  const SyncFailure({
    required super.message,
    this.operationId,
    super.code,
  });

  @override
  List<Object?> get props => [message, code, operationId];
}
