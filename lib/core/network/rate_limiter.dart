import 'dart:async';
import 'dart:collection';
import '../constants/api_constants.dart';

class ApiStats {
  final int requestsInLastMinute;
  final int? remainingQuota;
  final int? quotaResetsInSeconds;
  final int failedRequests;
  final DateTime lastRequestTime;

  const ApiStats({
    this.requestsInLastMinute = 0,
    this.remainingQuota,
    this.quotaResetsInSeconds,
    this.failedRequests = 0,
    required this.lastRequestTime,
  });

  ApiStats copyWith({
    int? requestsInLastMinute,
    int? remainingQuota,
    int? quotaResetsInSeconds,
    int? failedRequests,
    DateTime? lastRequestTime,
  }) {
    return ApiStats(
      requestsInLastMinute: requestsInLastMinute ?? this.requestsInLastMinute,
      remainingQuota: remainingQuota ?? this.remainingQuota,
      quotaResetsInSeconds: quotaResetsInSeconds ?? this.quotaResetsInSeconds,
      failedRequests: failedRequests ?? this.failedRequests,
      lastRequestTime: lastRequestTime ?? this.lastRequestTime,
    );
  }
}

class RateLimiter {
  final Queue<DateTime> _requestTimestamps = Queue();
  int? _remainingQuota;
  int? _quotaResetsInSeconds;
  int _failedRequests = 0;
  DateTime? _lastRequestTime;
  Completer<void>? _waitingCompleter;

  static const Duration _windowDuration = Duration(minutes: 1);

  ApiStats get stats => ApiStats(
        requestsInLastMinute: _getRequestsInWindow(),
        remainingQuota: _remainingQuota,
        quotaResetsInSeconds: _quotaResetsInSeconds,
        failedRequests: _failedRequests,
        lastRequestTime: _lastRequestTime ?? DateTime.now(),
      );

  int _getRequestsInWindow() {
    _cleanOldTimestamps();
    return _requestTimestamps.length;
  }

  void _cleanOldTimestamps() {
    final cutoff = DateTime.now().subtract(_windowDuration);
    while (_requestTimestamps.isNotEmpty &&
        _requestTimestamps.first.isBefore(cutoff)) {
      _requestTimestamps.removeFirst();
    }
  }

  Future<void> waitForSlot() async {
    // Wait for any existing waiter to complete
    if (_waitingCompleter != null) {
      await _waitingCompleter!.future;
    }

    if (_lastRequestTime != null) {
      final elapsed = DateTime.now().difference(_lastRequestTime!);
      if (elapsed < ApiConstants.minRequestInterval) {
        _waitingCompleter = Completer<void>();
        await Future.delayed(ApiConstants.minRequestInterval - elapsed);
        _waitingCompleter?.complete();
        _waitingCompleter = null;
      }
    }
  }

  void recordRequest() {
    _lastRequestTime = DateTime.now();
    _requestTimestamps.add(_lastRequestTime!);
    _cleanOldTimestamps();
  }

  void updateFromHeaders(Map<String, dynamic> headers) {
    final quotaRemaining = headers[ApiConstants.quotaRemainingHeader];
    final quotaResetsIn = headers[ApiConstants.quotaResetsInHeader];

    if (quotaRemaining != null) {
      _remainingQuota = int.tryParse(quotaRemaining.toString());
    }
    if (quotaResetsIn != null) {
      _quotaResetsInSeconds = int.tryParse(quotaResetsIn.toString());
    }
  }

  void recordFailure() {
    _failedRequests++;
  }

  void recordSuccess() {
    // Reset failed requests on successful request
    // Keep a minimum of 0
    if (_failedRequests > 0) {
      _failedRequests--;
    }
  }

  void resetFailureCount() {
    _failedRequests = 0;
  }

  bool get isQuotaLow {
    if (_remainingQuota == null) return false;
    return _remainingQuota! < 10;
  }

  bool get isQuotaExhausted {
    if (_remainingQuota == null) return false;
    return _remainingQuota! <= 0;
  }

  Duration? get timeUntilQuotaReset {
    if (_quotaResetsInSeconds == null) return null;
    return Duration(seconds: _quotaResetsInSeconds!);
  }
}
