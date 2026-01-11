import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/network/sync_queue.dart';
import '../../core/errors/exceptions.dart';
import '../../data/datasources/remote/toggl_api.dart';
import 'settings_provider.dart';

final connectivityProvider = StreamProvider<List<ConnectivityResult>>((ref) {
  return Connectivity().onConnectivityChanged;
});

final isOnlineProvider = Provider<bool>((ref) {
  final connectivity = ref.watch(connectivityProvider);
  return connectivity.when(
    data: (results) => !results.contains(ConnectivityResult.none),
    loading: () => true,
    error: (_, __) => true,
  );
});

final syncServiceProvider = Provider<SyncService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final api = ref.watch(togglApiProvider);
  final syncQueue = ref.watch(syncQueueProvider.notifier);
  final authState = ref.watch(authStateProvider);

  return SyncService(apiClient, api, syncQueue, authState);
});

class SyncService {
  final ApiClient _apiClient;
  final TogglApi _api;
  final SyncQueueNotifier _syncQueue;
  final AuthState _authState;
  bool _isSyncing = false;

  SyncService(this._apiClient, this._api, this._syncQueue, this._authState);

  bool get isSyncing => _isSyncing;
  int? get workspaceId => _authState.selectedWorkspaceId;

  Future<void> syncPendingOperations() async {
    if (_isSyncing || workspaceId == null || !_apiClient.hasToken) {
      return;
    }

    _isSyncing = true;
    _syncQueue.setSyncing(true);

    try {
      final operations = _syncQueue.getPendingOperations();

      for (final operation in operations) {
        try {
          await _processOperation(operation);
          _syncQueue.updateOperation(
            operation.id,
            SyncOperationStatus.completed,
          );
        } on RateLimitException catch (e) {
          // Stop syncing and wait
          _syncQueue.updateOperation(
            operation.id,
            SyncOperationStatus.failed,
            errorMessage: 'Rate limit: wait ${e.resetsInSeconds}s',
          );
          break;
        } on NetworkException catch (e) {
          _syncQueue.updateOperation(
            operation.id,
            SyncOperationStatus.failed,
            errorMessage: e.message,
          );
        } catch (e) {
          _syncQueue.updateOperation(
            operation.id,
            SyncOperationStatus.failed,
            errorMessage: e.toString(),
          );
        }

        // Small delay between operations
        await Future.delayed(const Duration(milliseconds: 500));
      }

      // Clean up completed operations
      _syncQueue.removeCompleted();
      _syncQueue.setLastSyncTime(DateTime.now());
    } finally {
      _isSyncing = false;
      _syncQueue.setSyncing(false);
    }
  }

  Future<void> _processOperation(SyncOperation operation) async {
    switch (operation.type) {
      case SyncOperationType.createTimeEntry:
        await _syncCreateTimeEntry(operation);
        break;
      case SyncOperationType.updateTimeEntry:
        await _syncUpdateTimeEntry(operation);
        break;
      case SyncOperationType.deleteTimeEntry:
        await _syncDeleteTimeEntry(operation);
        break;
      case SyncOperationType.stopTimeEntry:
        await _syncStopTimeEntry(operation);
        break;
    }
  }

  Future<void> _syncCreateTimeEntry(SyncOperation operation) async {
    final wsId = operation.payload['workspaceId'] as int;
    final data = operation.payload['data'] as Map<String, dynamic>;

    // Create a minimal time entry for the API call
    final start = DateTime.parse(data['start'] as String);

    await _apiClient.post(
      '/workspaces/$wsId/time_entries',
      data: {
        'workspace_id': wsId,
        'start': start.toUtc().toIso8601String(),
        'duration': data['duration'] ?? -1,
        if (data['project_id'] != null) 'project_id': data['project_id'],
        if (data['description'] != null) 'description': data['description'],
        'created_with': 'ToggleBridge',
      },
    );
  }

  Future<void> _syncUpdateTimeEntry(SyncOperation operation) async {
    final wsId = operation.payload['workspaceId'] as int;
    final entryId = operation.payload['entryId'] as int;
    final updates = operation.payload['updates'] as Map<String, dynamic>;

    await _api.updateTimeEntry(wsId, entryId, updates);
  }

  Future<void> _syncDeleteTimeEntry(SyncOperation operation) async {
    final wsId = operation.payload['workspaceId'] as int;
    final entryId = operation.payload['entryId'] as int;

    await _api.deleteTimeEntry(wsId, entryId);
  }

  Future<void> _syncStopTimeEntry(SyncOperation operation) async {
    final wsId = operation.payload['workspaceId'] as int;
    final entryId = operation.payload['entryId'] as int;
    final stop = operation.payload['stop'] as String?;

    await _api.stopTimeEntry(wsId, entryId);

    if (stop != null) {
      await _api.updateTimeEntry(wsId, entryId, {'stop': stop});
    }
  }

  Future<void> retryFailedOperations() async {
    _syncQueue.retryFailed();
    await syncPendingOperations();
  }

  void clearAllOperations() {
    _syncQueue.clearAll();
  }
}

// Auto-sync when coming online
final autoSyncProvider = Provider<void>((ref) {
  final isOnline = ref.watch(isOnlineProvider);
  final syncService = ref.watch(syncServiceProvider);
  final syncStatus = ref.watch(syncStatusProvider);

  if (isOnline && syncStatus.hasPending && !syncStatus.isSyncing) {
    // Trigger sync after a short delay
    Future.delayed(const Duration(seconds: 2), () {
      syncService.syncPendingOperations();
    });
  }
});
