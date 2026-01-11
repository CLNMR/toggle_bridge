import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/project.dart';
import '../../data/repositories/project_repository.dart';
import 'settings_provider.dart';

class ProjectsState {
  final List<Project> allProjects;
  final List<Project> favoriteProjects;
  final List<Project> searchResults;
  final String searchQuery;
  final bool isLoading;
  final String? error;

  const ProjectsState({
    this.allProjects = const [],
    this.favoriteProjects = const [],
    this.searchResults = const [],
    this.searchQuery = '',
    this.isLoading = false,
    this.error,
  });

  ProjectsState copyWith({
    List<Project>? allProjects,
    List<Project>? favoriteProjects,
    List<Project>? searchResults,
    String? searchQuery,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return ProjectsState(
      allProjects: allProjects ?? this.allProjects,
      favoriteProjects: favoriteProjects ?? this.favoriteProjects,
      searchResults: searchResults ?? this.searchResults,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }

  List<Project> get activeProjects => allProjects.where((p) => p.active).toList();

  List<Project> get displayedProjects {
    if (searchQuery.isNotEmpty) {
      return searchResults;
    }
    return activeProjects;
  }
}

final projectsProvider =
    StateNotifierProvider<ProjectsNotifier, ProjectsState>((ref) {
  final repository = ref.watch(projectRepositoryProvider);
  final authState = ref.watch(authStateProvider);
  return ProjectsNotifier(repository, authState);
});

class ProjectsNotifier extends StateNotifier<ProjectsState> {
  final ProjectRepository _repository;
  final AuthState _authState;

  ProjectsNotifier(this._repository, this._authState) : super(const ProjectsState()) {
    _loadProjects();
  }

  int? get _workspaceId => _authState.selectedWorkspaceId;

  Future<void> _loadProjects() async {
    if (_workspaceId == null) return;

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final allProjects = await _repository.getAllProjects(_workspaceId!);
      final favoriteProjects = await _repository.getFavoriteProjects();

      state = state.copyWith(
        allProjects: allProjects,
        favoriteProjects: favoriteProjects,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> search(String query) async {
    if (_workspaceId == null) return;

    state = state.copyWith(searchQuery: query);

    if (query.isEmpty) {
      state = state.copyWith(searchResults: []);
      return;
    }

    try {
      final results = await _repository.searchProjects(_workspaceId!, query);
      state = state.copyWith(searchResults: results);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  void clearSearch() {
    state = state.copyWith(searchQuery: '', searchResults: []);
  }

  Future<void> toggleFavorite(int projectId) async {
    final project = state.allProjects.firstWhere((p) => p.id == projectId);
    final newFavoriteStatus = !project.isFavorite;

    try {
      await _repository.toggleFavorite(projectId, newFavoriteStatus);

      // Update local state
      final updatedProjects = state.allProjects.map((p) {
        if (p.id == projectId) {
          return p.copyWith(isFavorite: newFavoriteStatus);
        }
        return p;
      }).toList();

      final updatedFavorites = newFavoriteStatus
          ? [...state.favoriteProjects, project.copyWith(isFavorite: true)]
          : state.favoriteProjects.where((p) => p.id != projectId).toList();

      state = state.copyWith(
        allProjects: updatedProjects,
        favoriteProjects: updatedFavorites,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> reorderFavorites(int oldIndex, int newIndex) async {
    final favorites = List<Project>.from(state.favoriteProjects);

    if (newIndex > oldIndex) {
      newIndex -= 1;
    }

    final item = favorites.removeAt(oldIndex);
    favorites.insert(newIndex, item);

    state = state.copyWith(favoriteProjects: favorites);

    try {
      final projectIds = favorites.map((p) => p.id).toList();
      await _repository.updateFavoriteSortOrder(projectIds);
    } catch (e) {
      // Revert on error
      await _loadProjects();
    }
  }

  Future<void> syncProjects() async {
    if (_workspaceId == null) return;

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      await _repository.syncProjects(_workspaceId!);
      await _loadProjects();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> refresh() async {
    await _loadProjects();
  }

  Project? getProjectById(int id) {
    try {
      return state.allProjects.firstWhere((p) => p.id == id);
    } catch (e) {
      return null;
    }
  }
}
