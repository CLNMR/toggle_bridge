import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/time_entry.dart';
import '../../data/repositories/time_entry_repository.dart';
import '../../data/repositories/auth_repository.dart';
import 'settings_provider.dart';

class TimerState {
  final TimeEntry? currentEntry;
  final Duration elapsed;
  final bool isLoading;
  final String? error;

  const TimerState({
    this.currentEntry,
    this.elapsed = Duration.zero,
    this.isLoading = false,
    this.error,
  });

  TimerState copyWith({
    TimeEntry? currentEntry,
    Duration? elapsed,
    bool? isLoading,
    String? error,
    bool clearEntry = false,
    bool clearError = false,
  }) {
    return TimerState(
      currentEntry: clearEntry ? null : (currentEntry ?? this.currentEntry),
      elapsed: elapsed ?? this.elapsed,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }

  bool get isRunning => currentEntry != null && currentEntry!.isRunning;
}

final timerProvider = StateNotifierProvider<TimerNotifier, TimerState>((ref) {
  final repository = ref.watch(timeEntryRepositoryProvider);
  final authState = ref.watch(authStateProvider);
  return TimerNotifier(repository, authState);
});

class TimerNotifier extends StateNotifier<TimerState> {
  final TimeEntryRepository _repository;
  final AuthState _authState;
  Timer? _ticker;

  TimerNotifier(this._repository, this._authState) : super(const TimerState()) {
    _loadCurrentTimer();
  }

  int? get _workspaceId => _authState.selectedWorkspaceId;

  Future<void> _loadCurrentTimer() async {
    if (_workspaceId == null) return;

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final entry = await _repository.getCurrentTimer();
      state = state.copyWith(
        currentEntry: entry,
        elapsed: entry?.elapsed ?? Duration.zero,
        isLoading: false,
        clearEntry: entry == null,
      );

      if (entry != null && entry.isRunning) {
        _startTicker();
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.currentEntry != null && state.currentEntry!.isRunning) {
        state = state.copyWith(elapsed: state.currentEntry!.elapsed);
      }
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  Future<void> startTimer({
    int? projectId,
    String? description,
    DateTime? startTime,
  }) async {
    if (_workspaceId == null) {
      state = state.copyWith(error: 'No workspace selected');
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      // Stop current timer if running
      if (state.currentEntry != null && state.currentEntry!.isRunning) {
        await stopTimer(stopTime: startTime);
      }

      // Start new timer
      final entry = await _repository.startTimer(
        workspaceId: _workspaceId!,
        projectId: projectId,
        description: description,
        startTime: startTime,
      );

      state = state.copyWith(
        currentEntry: entry,
        elapsed: entry.elapsed,
        isLoading: false,
      );

      _startTicker();
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> stopTimer({DateTime? stopTime}) async {
    if (_workspaceId == null || state.currentEntry == null) return;

    final entryId = state.currentEntry!.id;
    if (entryId == null) {
      state = state.copyWith(error: 'Cannot stop unsynced entry');
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      await _repository.stopTimer(
        workspaceId: _workspaceId!,
        entryId: entryId,
        stopTime: stopTime,
      );

      _stopTicker();
      state = state.copyWith(
        isLoading: false,
        clearEntry: true,
        elapsed: Duration.zero,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> switchProject({
    required int projectId,
    DateTime? switchTime,
  }) async {
    final currentDescription = state.currentEntry?.description;

    await startTimer(
      projectId: projectId,
      description: currentDescription,
      startTime: switchTime,
    );
  }

  Future<void> refresh() async {
    await _loadCurrentTimer();
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }
}
