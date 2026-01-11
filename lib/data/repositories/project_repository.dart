import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import '../datasources/local/database.dart';
import '../datasources/remote/toggl_api.dart';
import '../models/project.dart' as model;
import '../../core/errors/exceptions.dart';

final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final api = ref.watch(togglApiProvider);
  return ProjectRepository(db, api);
});

class ProjectRepository {
  final AppDatabase _db;
  final TogglApi _api;

  ProjectRepository(this._db, this._api);

  // Get all projects
  Future<List<model.Project>> getAllProjects(int workspaceId) async {
    try {
      // Get from API
      final remote = await _api.getProjects(workspaceId, activeOnly: false);

      // Get local favorites to preserve them
      final localFavorites = await _db.getFavoriteProjects();
      final favoriteIds = localFavorites.map((p) => p.id).toSet();

      // Save to local, preserving favorite status
      for (final project in remote) {
        final isFavorite = favoriteIds.contains(project.id);
        final localProject = localFavorites.firstWhere(
          (p) => p.id == project.id,
          orElse: () => Project(
            id: project.id,
            workspaceId: project.workspaceId,
            name: project.name,
            color: project.color,
            clientId: project.clientId,
            clientName: project.clientName,
            active: project.active,
            billable: project.billable,
            isFavorite: false,
            sortOrder: null,
          ),
        );

        await _db.insertProject(ProjectsCompanion(
          id: Value(project.id),
          workspaceId: Value(project.workspaceId),
          name: Value(project.name),
          color: Value(project.color),
          clientId: Value(project.clientId),
          clientName: Value(project.clientName),
          active: Value(project.active),
          billable: Value(project.billable),
          isFavorite: Value(isFavorite),
          sortOrder: Value(localProject.sortOrder),
        ));
      }

      // Return with local favorite status
      return remote.map((p) {
        final isFavorite = favoriteIds.contains(p.id);
        return p.copyWith(isFavorite: isFavorite);
      }).toList();
    } on NetworkException {
      // Offline - get from local
      final local = await _db.getAllProjects();
      return local.map(_mapToModel).toList();
    }
  }

  // Get active projects only
  Future<List<model.Project>> getActiveProjects(int workspaceId) async {
    try {
      final remote = await _api.getProjects(workspaceId, activeOnly: true);

      // Get local favorites
      final localFavorites = await _db.getFavoriteProjects();
      final favoriteIds = localFavorites.map((p) => p.id).toSet();

      return remote.map((p) {
        final isFavorite = favoriteIds.contains(p.id);
        return p.copyWith(isFavorite: isFavorite);
      }).toList();
    } on NetworkException {
      final local = await _db.getActiveProjects();
      return local.map(_mapToModel).toList();
    }
  }

  // Get favorite projects
  Future<List<model.Project>> getFavoriteProjects() async {
    final local = await _db.getFavoriteProjects();
    return local.map(_mapToModel).toList();
  }

  // Toggle favorite status
  Future<void> toggleFavorite(int projectId, bool isFavorite) async {
    final project = await _db.getProjectById(projectId);
    if (project == null) return;

    int? sortOrder;
    if (isFavorite) {
      // Get the next sort order
      final favorites = await _db.getFavoriteProjects();
      sortOrder = favorites.isEmpty
          ? 0
          : favorites.map((p) => p.sortOrder ?? 0).reduce((a, b) => a > b ? a : b) + 1;
    }

    await _db.updateProject(ProjectsCompanion(
      id: Value(projectId),
      isFavorite: Value(isFavorite),
      sortOrder: Value(sortOrder),
    ));
  }

  // Update favorite sort order
  Future<void> updateFavoriteSortOrder(List<int> projectIds) async {
    for (var i = 0; i < projectIds.length; i++) {
      await _db.updateProject(ProjectsCompanion(
        id: Value(projectIds[i]),
        sortOrder: Value(i),
      ));
    }
  }

  // Search projects
  Future<List<model.Project>> searchProjects(int workspaceId, String query) async {
    if (query.isEmpty) {
      return getActiveProjects(workspaceId);
    }

    final projects = await getActiveProjects(workspaceId);
    final lowerQuery = query.toLowerCase();

    return projects.where((p) {
      return p.name.toLowerCase().contains(lowerQuery) ||
          (p.clientName?.toLowerCase().contains(lowerQuery) ?? false);
    }).toList();
  }

  // Get project by ID
  Future<model.Project?> getProjectById(int projectId) async {
    final local = await _db.getProjectById(projectId);
    if (local != null) {
      return _mapToModel(local);
    }
    return null;
  }

  // Sync projects from API
  Future<void> syncProjects(int workspaceId) async {
    await getAllProjects(workspaceId);
  }

  model.Project _mapToModel(Project project) {
    return model.Project(
      id: project.id,
      workspaceId: project.workspaceId,
      name: project.name,
      color: project.color,
      clientId: project.clientId,
      clientName: project.clientName,
      active: project.active,
      billable: project.billable,
      isFavorite: project.isFavorite,
      sortOrder: project.sortOrder,
    );
  }
}
