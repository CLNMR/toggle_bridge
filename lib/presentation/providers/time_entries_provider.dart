import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/time_entry.dart';
import '../../data/repositories/time_entry_repository.dart';
import 'settings_provider.dart';

class TimeEntriesState {
  final DateTime selectedDate;
  final List<TimeEntry> entries;
  final bool isLoading;
  final String? error;

  const TimeEntriesState({
    required this.selectedDate,
    this.entries = const [],
    this.isLoading = false,
    this.error,
  });

  TimeEntriesState copyWith({
    DateTime? selectedDate,
    List<TimeEntry>? entries,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return TimeEntriesState(
      selectedDate: selectedDate ?? this.selectedDate,
      entries: entries ?? this.entries,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }

  Duration get totalDuration {
    return entries.fold(Duration.zero, (total, entry) {
      if (entry.duration >= 0) {
        return total + Duration(seconds: entry.duration);
      }
      return total + entry.elapsed;
    });
  }
}

final timeEntriesProvider =
    StateNotifierProvider<TimeEntriesNotifier, TimeEntriesState>((ref) {
  final repository = ref.watch(timeEntryRepositoryProvider);
  final authState = ref.watch(authStateProvider);
  return TimeEntriesNotifier(repository, authState);
});

class TimeEntriesNotifier extends StateNotifier<TimeEntriesState> {
  final TimeEntryRepository _repository;
  final AuthState _authState;

  TimeEntriesNotifier(this._repository, this._authState)
      : super(TimeEntriesState(selectedDate: DateTime.now())) {
    _loadEntries();
  }

  int? get _workspaceId => _authState.selectedWorkspaceId;

  Future<void> _loadEntries() async {
    if (_workspaceId == null) return;

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final entries = await _repository.getTimeEntriesForDate(state.selectedDate);
      // Sort by start time
      entries.sort((a, b) => a.start.compareTo(b.start));
      state = state.copyWith(entries: entries, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> selectDate(DateTime date) async {
    state = state.copyWith(selectedDate: date);
    await _loadEntries();
  }

  Future<void> goToNextDay() async {
    final nextDay = state.selectedDate.add(const Duration(days: 1));
    await selectDate(nextDay);
  }

  Future<void> goToPreviousDay() async {
    final previousDay = state.selectedDate.subtract(const Duration(days: 1));
    await selectDate(previousDay);
  }

  Future<void> goToToday() async {
    await selectDate(DateTime.now());
  }

  Future<void> updateEntry({
    required int entryId,
    DateTime? start,
    DateTime? stop,
    int? projectId,
    String? description,
  }) async {
    if (_workspaceId == null) return;

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      await _repository.updateTimeEntry(
        workspaceId: _workspaceId!,
        entryId: entryId,
        start: start,
        stop: stop,
        projectId: projectId,
        description: description,
      );
      await _loadEntries();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> deleteEntry(int entryId) async {
    if (_workspaceId == null) return;

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      await _repository.deleteTimeEntry(
        workspaceId: _workspaceId!,
        entryId: entryId,
      );
      await _loadEntries();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> deleteAndExtendPrevious({
    required int entryId,
    required int previousEntryId,
  }) async {
    if (_workspaceId == null) return;

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      await _repository.deleteAndExtendPrevious(
        workspaceId: _workspaceId!,
        entryId: entryId,
        previousEntryId: previousEntryId,
      );
      await _loadEntries();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> splitEntry(int entryId) async {
    if (_workspaceId == null) return;

    final entry = state.entries.firstWhere((e) => e.id == entryId);
    final stopTime = entry.stop ?? DateTime.now();
    final midPoint = entry.start.add(
      Duration(seconds: stopTime.difference(entry.start).inSeconds ~/ 2),
    );

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      await _repository.splitTimeEntry(
        workspaceId: _workspaceId!,
        entryId: entryId,
        splitAt: midPoint,
      );
      await _loadEntries();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> adjustBoundary({
    required int firstEntryId,
    required int secondEntryId,
    required DateTime newBoundary,
  }) async {
    if (_workspaceId == null) return;

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      // Update first entry's stop time
      await _repository.updateTimeEntry(
        workspaceId: _workspaceId!,
        entryId: firstEntryId,
        stop: newBoundary,
      );

      // Update second entry's start time
      await _repository.updateTimeEntry(
        workspaceId: _workspaceId!,
        entryId: secondEntryId,
        start: newBoundary,
      );

      await _loadEntries();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> refresh() async {
    await _loadEntries();
  }
}
