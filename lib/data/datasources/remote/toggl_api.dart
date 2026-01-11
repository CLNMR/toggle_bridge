import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../models/time_entry.dart';
import '../../models/project.dart';
import '../../models/client.dart';
import '../../models/workspace.dart';

final togglApiProvider = Provider<TogglApi>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return TogglApi(apiClient);
});

class TogglApi {
  final ApiClient _apiClient;

  TogglApi(this._apiClient);

  // User
  Future<Map<String, dynamic>> getMe() async {
    final response = await _apiClient.get<Map<String, dynamic>>(ApiConstants.me);
    return response.data!;
  }

  // Workspaces
  Future<List<Workspace>> getWorkspaces() async {
    final response = await _apiClient.get<List<dynamic>>(ApiConstants.workspaces);
    return (response.data ?? [])
        .map((json) => Workspace.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  // Time Entries
  Future<TimeEntry?> getCurrentTimeEntry() async {
    final response = await _apiClient.get<Map<String, dynamic>?>(
      ApiConstants.currentTimeEntry,
    );
    if (response.data == null) return null;
    return TimeEntry.fromJson(response.data!);
  }

  Future<List<TimeEntry>> getTimeEntries({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final queryParams = <String, dynamic>{};

    if (startDate != null) {
      queryParams['start_date'] = startDate.toUtc().toIso8601String();
    }
    if (endDate != null) {
      queryParams['end_date'] = endDate.toUtc().toIso8601String();
    }

    final response = await _apiClient.get<List<dynamic>>(
      ApiConstants.timeEntries,
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );

    return (response.data ?? [])
        .map((json) => TimeEntry.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<TimeEntry> createTimeEntry(int workspaceId, TimeEntry entry) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      ApiConstants.createTimeEntry(workspaceId),
      data: entry.toCreateJson(),
    );
    return TimeEntry.fromJson(response.data!);
  }

  Future<TimeEntry> updateTimeEntry(
    int workspaceId,
    int entryId,
    Map<String, dynamic> updates,
  ) async {
    final response = await _apiClient.put<Map<String, dynamic>>(
      ApiConstants.timeEntry(workspaceId, entryId),
      data: updates,
    );
    return TimeEntry.fromJson(response.data!);
  }

  Future<TimeEntry> stopTimeEntry(int workspaceId, int entryId) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      ApiConstants.stopTimeEntry(workspaceId, entryId),
    );
    return TimeEntry.fromJson(response.data!);
  }

  Future<void> deleteTimeEntry(int workspaceId, int entryId) async {
    await _apiClient.delete(ApiConstants.timeEntry(workspaceId, entryId));
  }

  // Projects
  Future<List<Project>> getProjects(int workspaceId, {bool activeOnly = true}) async {
    final queryParams = <String, dynamic>{};
    if (activeOnly) {
      queryParams['active'] = 'true';
    }

    final response = await _apiClient.get<List<dynamic>>(
      ApiConstants.projects(workspaceId),
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );

    return (response.data ?? [])
        .map((json) => Project.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<Project> getProject(int workspaceId, int projectId) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      ApiConstants.project(workspaceId, projectId),
    );
    return Project.fromJson(response.data!);
  }

  // Clients
  Future<List<Client>> getClients(int workspaceId) async {
    final response = await _apiClient.get<List<dynamic>>(
      ApiConstants.clients(workspaceId),
    );

    return (response.data ?? [])
        .map((json) => Client.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  // Test connection
  Future<bool> testConnection() async {
    try {
      await getMe();
      return true;
    } catch (e) {
      return false;
    }
  }
}
