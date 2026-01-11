import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../datasources/local/database.dart' hide Workspace;
import '../datasources/remote/toggl_api.dart';
import '../models/workspace.dart';
import '../../core/network/api_client.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final api = ref.watch(togglApiProvider);
  final db = ref.watch(databaseProvider);
  return AuthRepository(apiClient, api, db);
});

class AuthState {
  final bool isAuthenticated;
  final String? apiToken;
  final int? selectedWorkspaceId;
  final List<Workspace> workspaces;
  final String? email;
  final String? fullName;

  const AuthState({
    this.isAuthenticated = false,
    this.apiToken,
    this.selectedWorkspaceId,
    this.workspaces = const [],
    this.email,
    this.fullName,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    String? apiToken,
    int? selectedWorkspaceId,
    List<Workspace>? workspaces,
    String? email,
    String? fullName,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      apiToken: apiToken ?? this.apiToken,
      selectedWorkspaceId: selectedWorkspaceId ?? this.selectedWorkspaceId,
      workspaces: workspaces ?? this.workspaces,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
    );
  }

  Workspace? get selectedWorkspace {
    if (selectedWorkspaceId == null) return null;
    try {
      return workspaces.firstWhere((w) => w.id == selectedWorkspaceId);
    } catch (e) {
      return workspaces.isNotEmpty ? workspaces.first : null;
    }
  }
}

class AuthRepository {
  final ApiClient _apiClient;
  final TogglApi _api;
  final AppDatabase _db;

  static const String _tokenKey = 'api_token';
  static const String _workspaceKey = 'selected_workspace';

  AuthRepository(this._apiClient, this._api, this._db);

  // Initialize auth state from stored credentials
  Future<AuthState> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final workspaceId = prefs.getInt(_workspaceKey);

    print('[DEBUG AuthRepository] initialize() called');
    print('[DEBUG AuthRepository] Stored token exists: ${token != null && token.isNotEmpty}');
    print('[DEBUG AuthRepository] Stored workspaceId: $workspaceId');

    if (token == null || token.isEmpty) {
      print('[DEBUG AuthRepository] No stored token, returning unauthenticated state');
      return const AuthState();
    }

    _apiClient.setApiToken(token);

    try {
      // Fetch user info and workspaces
      print('[DEBUG AuthRepository] Verifying stored token with API...');
      final userData = await _api.getMe();
      final workspaces = await _api.getWorkspaces();

      // Determine workspace to use
      int? selectedId = workspaceId;
      if (selectedId == null || !workspaces.any((w) => w.id == selectedId)) {
        selectedId = userData['default_workspace_id'] as int?;
        if (selectedId != null) {
          await prefs.setInt(_workspaceKey, selectedId);
        }
      }

      print('[DEBUG AuthRepository] Token verified successfully');
      return AuthState(
        isAuthenticated: true,
        apiToken: token,
        selectedWorkspaceId: selectedId,
        workspaces: workspaces,
        email: userData['email'] as String?,
        fullName: userData['fullname'] as String?,
      );
    } catch (e) {
      print('[DEBUG AuthRepository] initialize() failed: $e');
      print('[DEBUG AuthRepository] Exception type: ${e.runtimeType}');

      // Check if this is an auth error (invalid token) vs network/rate limit error
      final isAuthError = e.toString().contains('401') ||
                          e.toString().contains('403') ||
                          e.toString().contains('Authentication');

      if (isAuthError) {
        // Token is invalid, clear it and require re-authentication
        print('[DEBUG AuthRepository] Auth error - token invalid, clearing');
        await prefs.remove(_tokenKey);
        _apiClient.setApiToken(null);
        return const AuthState();
      }

      // Network or rate limit error - trust the stored token
      print('[DEBUG AuthRepository] Network/rate limit error - trusting stored token');
      return AuthState(
        isAuthenticated: true,
        apiToken: token,
        selectedWorkspaceId: workspaceId,
      );
    }
  }

  // Login with API token
  Future<AuthState> login(String apiToken) async {
    print('[DEBUG AuthRepository] login() called');
    print('[DEBUG AuthRepository] Setting API token on client...');
    _apiClient.setApiToken(apiToken);
    print('[DEBUG AuthRepository] API client hasToken: ${_apiClient.hasToken}');

    try {
      print('[DEBUG AuthRepository] Calling _api.getMe()...');
      final userData = await _api.getMe();
      print('[DEBUG AuthRepository] getMe() succeeded: $userData');

      print('[DEBUG AuthRepository] Calling _api.getWorkspaces()...');
      final workspaces = await _api.getWorkspaces();
      print('[DEBUG AuthRepository] getWorkspaces() returned ${workspaces.length} workspaces');

      final defaultWorkspaceId = userData['default_workspace_id'] as int?;
      print('[DEBUG AuthRepository] defaultWorkspaceId: $defaultWorkspaceId');

      // Save credentials
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, apiToken);
      if (defaultWorkspaceId != null) {
        await prefs.setInt(_workspaceKey, defaultWorkspaceId);
      }
      print('[DEBUG AuthRepository] Credentials saved to SharedPreferences');

      return AuthState(
        isAuthenticated: true,
        apiToken: apiToken,
        selectedWorkspaceId: defaultWorkspaceId,
        workspaces: workspaces,
        email: userData['email'] as String?,
        fullName: userData['fullname'] as String?,
      );
    } catch (e) {
      print('[DEBUG AuthRepository] login() failed with exception: $e');
      print('[DEBUG AuthRepository] Exception type: ${e.runtimeType}');
      _apiClient.setApiToken(null);
      rethrow;
    }
  }

  // Logout
  Future<void> logout() async {
    _apiClient.setApiToken(null);

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_workspaceKey);

    // Clear local database
    await _db.clearAllData();
  }

  // Select workspace
  Future<void> selectWorkspace(int workspaceId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_workspaceKey, workspaceId);
  }

  // Test connection
  Future<bool> testConnection() async {
    return _api.testConnection();
  }

  // Get stored token
  Future<String?> getStoredToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  // Get stored workspace ID
  Future<int?> getStoredWorkspaceId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_workspaceKey);
  }
}
