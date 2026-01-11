class ApiConstants {
  // Set to true to use mock server at localhost:8080
  // Run: dart run tools/mock_toggl_server.dart
  static const bool useMockServer = true;

  static const String _prodUrl = 'https://api.track.toggl.com/api/v9';
  static const String _mockUrl = 'http://localhost:8080/api/v9';

  static String get baseUrl => useMockServer ? _mockUrl : _prodUrl;
  static const String userAgent = 'ToggleBridge/1.0.0';

  // Endpoints
  static const String me = '/me';
  static const String currentTimeEntry = '/me/time_entries/current';
  static const String timeEntries = '/me/time_entries';
  static String timeEntry(int workspaceId, int entryId) =>
      '/workspaces/$workspaceId/time_entries/$entryId';
  static String createTimeEntry(int workspaceId) =>
      '/workspaces/$workspaceId/time_entries';
  static String stopTimeEntry(int workspaceId, int entryId) =>
      '/workspaces/$workspaceId/time_entries/$entryId/stop';
  static String projects(int workspaceId) => '/workspaces/$workspaceId/projects';
  static String project(int workspaceId, int projectId) =>
      '/workspaces/$workspaceId/projects/$projectId';
  static String clients(int workspaceId) => '/workspaces/$workspaceId/clients';
  static String workspaces = '/workspaces';

  // Rate limiting
  static const int safeRequestsPerSecond = 1;
  static const Duration minRequestInterval = Duration(milliseconds: 1000);

  // Headers
  static const String quotaRemainingHeader = 'x-toggl-quota-remaining';
  static const String quotaResetsInHeader = 'x-toggl-quota-resets-in';

  // Created with identifier
  static const String createdWith = 'ToggleBridge';
}
