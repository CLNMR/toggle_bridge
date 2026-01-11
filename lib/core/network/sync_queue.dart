import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SyncOperationType {
  createTimeEntry,
  updateTimeEntry,
  deleteTimeEntry,
  stopTimeEntry,
}

enum SyncOperationStatus {
  pending,
  inProgress,
  completed,
  failed,
}

class SyncOperation {
  final String id;
  final SyncOperationType type;
  final Map<String, dynamic> payload;
  final SyncOperationStatus status;
  final int retryCount;
  final DateTime createdAt;
  final String? errorMessage;

  const SyncOperation({
    required this.id,
    required this.type,
    required this.payload,
    this.status = SyncOperationStatus.pending,
    this.retryCount = 0,
    required this.createdAt,
    this.errorMessage,
  });

  SyncOperation copyWith({
    String? id,
    SyncOperationType? type,
    Map<String, dynamic>? payload,
    SyncOperationStatus? status,
    int? retryCount,
    DateTime? createdAt,
    String? errorMessage,
  }) {
    return SyncOperation(
      id: id ?? this.id,
      type: type ?? this.type,
      payload: payload ?? this.payload,
      status: status ?? this.status,
      retryCount: retryCount ?? this.retryCount,
      createdAt: createdAt ?? this.createdAt,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.index,
      'payload': payload,
      'status': status.index,
      'retryCount': retryCount,
      'createdAt': createdAt.toIso8601String(),
      'errorMessage': errorMessage,
    };
  }

  factory SyncOperation.fromJson(Map<String, dynamic> json) {
    return SyncOperation(
      id: json['id'] as String,
      type: SyncOperationType.values[json['type'] as int],
      payload: Map<String, dynamic>.from(json['payload'] as Map),
      status: SyncOperationStatus.values[json['status'] as int],
      retryCount: json['retryCount'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String),
      errorMessage: json['errorMessage'] as String?,
    );
  }
}

class SyncQueueState {
  final List<SyncOperation> operations;
  final bool isSyncing;
  final DateTime? lastSyncTime;

  const SyncQueueState({
    this.operations = const [],
    this.isSyncing = false,
    this.lastSyncTime,
  });

  SyncQueueState copyWith({
    List<SyncOperation>? operations,
    bool? isSyncing,
    DateTime? lastSyncTime,
  }) {
    return SyncQueueState(
      operations: operations ?? this.operations,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncTime: lastSyncTime ?? this.lastSyncTime,
    );
  }

  int get pendingCount =>
      operations.where((op) => op.status == SyncOperationStatus.pending).length;

  int get failedCount =>
      operations.where((op) => op.status == SyncOperationStatus.failed).length;

  bool get hasPending => pendingCount > 0;
  bool get hasFailed => failedCount > 0;
}

final syncQueueProvider =
    StateNotifierProvider<SyncQueueNotifier, SyncQueueState>((ref) {
  return SyncQueueNotifier();
});

class SyncQueueNotifier extends StateNotifier<SyncQueueState> {
  static const String _storageKey = 'sync_queue';
  static const int maxRetries = 3;

  SyncQueueNotifier() : super(const SyncQueueState()) {
    _loadFromStorage();
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_storageKey);
      if (data != null) {
        final List<dynamic> jsonList = jsonDecode(data);
        final operations = jsonList
            .map((json) => SyncOperation.fromJson(json as Map<String, dynamic>))
            .toList();
        state = state.copyWith(operations: operations);
      }
    } catch (e) {
      // Failed to load, start with empty queue
    }
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = state.operations.map((op) => op.toJson()).toList();
      await prefs.setString(_storageKey, jsonEncode(jsonList));
    } catch (e) {
      // Failed to save, operations will be lost on restart
    }
  }

  void addOperation(SyncOperation operation) {
    state = state.copyWith(
      operations: [...state.operations, operation],
    );
    _saveToStorage();
  }

  void updateOperation(String id, SyncOperationStatus status, {String? errorMessage}) {
    final operations = state.operations.map((op) {
      if (op.id == id) {
        return op.copyWith(
          status: status,
          retryCount: status == SyncOperationStatus.failed
              ? op.retryCount + 1
              : op.retryCount,
          errorMessage: errorMessage,
        );
      }
      return op;
    }).toList();

    state = state.copyWith(operations: operations);
    _saveToStorage();
  }

  void removeOperation(String id) {
    final operations = state.operations.where((op) => op.id != id).toList();
    state = state.copyWith(operations: operations);
    _saveToStorage();
  }

  void removeCompleted() {
    final operations = state.operations
        .where((op) => op.status != SyncOperationStatus.completed)
        .toList();
    state = state.copyWith(operations: operations);
    _saveToStorage();
  }

  void retryFailed() {
    final operations = state.operations.map((op) {
      if (op.status == SyncOperationStatus.failed && op.retryCount < maxRetries) {
        return op.copyWith(status: SyncOperationStatus.pending);
      }
      return op;
    }).toList();

    state = state.copyWith(operations: operations);
    _saveToStorage();
  }

  void setSyncing(bool syncing) {
    state = state.copyWith(isSyncing: syncing);
  }

  void setLastSyncTime(DateTime time) {
    state = state.copyWith(lastSyncTime: time);
    _saveToStorage();
  }

  List<SyncOperation> getPendingOperations() {
    return state.operations
        .where((op) =>
            op.status == SyncOperationStatus.pending ||
            (op.status == SyncOperationStatus.failed &&
                op.retryCount < maxRetries))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  void clearAll() {
    state = const SyncQueueState();
    _saveToStorage();
  }
}
