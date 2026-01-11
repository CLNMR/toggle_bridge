import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/auth_repository.dart';
import '../../core/network/api_client.dart';
import '../../core/network/rate_limiter.dart';
import '../../core/network/sync_queue.dart';

// Re-export AuthState for convenience
export '../../data/repositories/auth_repository.dart' show AuthState;

final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return AuthNotifier(repository);
});

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthNotifier(this._repository) : super(const AuthState()) {
    _initialize();
  }

  Future<void> _initialize() async {
    final authState = await _repository.initialize();
    state = authState;
  }

  Future<bool> login(String apiToken) async {
    print('[DEBUG AuthNotifier] login() called with token length: ${apiToken.length}');
    try {
      print('[DEBUG AuthNotifier] Calling _repository.login()...');
      final authState = await _repository.login(apiToken);
      print('[DEBUG AuthNotifier] Repository login succeeded');
      print('[DEBUG AuthNotifier] isAuthenticated: ${authState.isAuthenticated}');
      print('[DEBUG AuthNotifier] email: ${authState.email}');
      state = authState;
      return true;
    } catch (e) {
      print('[DEBUG AuthNotifier] Login failed with exception: $e');
      print('[DEBUG AuthNotifier] Exception type: ${e.runtimeType}');
      return false;
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const AuthState();
  }

  Future<void> selectWorkspace(int workspaceId) async {
    await _repository.selectWorkspace(workspaceId);
    state = state.copyWith(selectedWorkspaceId: workspaceId);
  }

  Future<bool> testConnection() async {
    return _repository.testConnection();
  }

  Future<void> refresh() async {
    await _initialize();
  }
}

// API Stats provider
final apiStatsProvider = Provider<ApiStats>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return apiClient.stats;
});

// Sync status provider
final syncStatusProvider = Provider<SyncQueueState>((ref) {
  return ref.watch(syncQueueProvider);
});

// Combined settings state
class SettingsState {
  final AuthState auth;
  final ApiStats apiStats;
  final SyncQueueState syncStatus;
  final bool isDarkMode;
  final bool notificationsEnabled;

  const SettingsState({
    this.auth = const AuthState(),
    required this.apiStats,
    this.syncStatus = const SyncQueueState(),
    this.isDarkMode = false,
    this.notificationsEnabled = true,
  });

  bool get isConnected => auth.isAuthenticated;
  bool get hasPendingSync => syncStatus.hasPending;
  bool get hasFailedSync => syncStatus.hasFailed;
}

final settingsStateProvider = Provider<SettingsState>((ref) {
  final auth = ref.watch(authStateProvider);
  final apiStats = ref.watch(apiStatsProvider);
  final syncStatus = ref.watch(syncStatusProvider);

  return SettingsState(
    auth: auth,
    apiStats: apiStats,
    syncStatus: syncStatus,
  );
});
