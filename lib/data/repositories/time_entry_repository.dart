import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../datasources/local/database.dart';
import '../datasources/remote/toggl_api.dart';
import '../models/time_entry.dart' as model;
import '../../core/errors/exceptions.dart';
import '../../core/network/sync_queue.dart';

final timeEntryRepositoryProvider = Provider<TimeEntryRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final api = ref.watch(togglApiProvider);
  final syncQueue = ref.watch(syncQueueProvider.notifier);
  return TimeEntryRepository(db, api, syncQueue);
});

class TimeEntryRepository {
  final AppDatabase _db;
  final TogglApi _api;
  final SyncQueueNotifier _syncQueue;
  final Uuid _uuid = const Uuid();

  TimeEntryRepository(this._db, this._api, this._syncQueue);

  // Get current running timer
  Future<model.TimeEntry?> getCurrentTimer() async {
    try {
      // First try to get from API
      final remote = await _api.getCurrentTimeEntry();
      if (remote != null) {
        await _saveTimeEntryToLocal(remote);
        return remote;
      }

      // Fallback to local
      final local = await _db.getCurrentTimeEntry();
      if (local != null) {
        return _mapToModel(local);
      }

      return null;
    } on NetworkException {
      // Offline - get from local
      final local = await _db.getCurrentTimeEntry();
      if (local != null) {
        return _mapToModel(local);
      }
      return null;
    }
  }

  // Get time entries for a specific date
  Future<List<model.TimeEntry>> getTimeEntriesForDate(DateTime date) async {
    try {
      // Get from API
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final remote = await _api.getTimeEntries(
        startDate: startOfDay,
        endDate: endOfDay,
      );

      // Save to local
      for (final entry in remote) {
        await _saveTimeEntryToLocal(entry);
      }

      return remote;
    } on NetworkException {
      // Offline - get from local
      final local = await _db.getTimeEntriesForDate(date);
      return local.map(_mapToModel).toList();
    }
  }

  // Start a new timer
  Future<model.TimeEntry> startTimer({
    required int workspaceId,
    int? projectId,
    String? description,
    DateTime? startTime,
  }) async {
    final localId = _uuid.v4();
    final start = startTime ?? DateTime.now().toUtc();

    final entry = model.TimeEntry(
      workspaceId: workspaceId,
      projectId: projectId,
      description: description,
      start: start,
      duration: -1,
      localId: localId,
      isSynced: false,
    );

    // Save locally first
    await _saveTimeEntryToLocal(entry);

    try {
      // Try to create on API
      final remote = await _api.createTimeEntry(workspaceId, entry);
      await _updateLocalWithRemote(localId, remote);
      return remote;
    } on NetworkException {
      // Queue for sync
      _syncQueue.addOperation(SyncOperation(
        id: _uuid.v4(),
        type: SyncOperationType.createTimeEntry,
        payload: {
          'localId': localId,
          'workspaceId': workspaceId,
          'data': entry.toCreateJson(),
        },
        createdAt: DateTime.now(),
      ));
      return entry;
    }
  }

  // Stop the current timer
  Future<model.TimeEntry?> stopTimer({
    required int workspaceId,
    required int entryId,
    DateTime? stopTime,
  }) async {
    final stop = stopTime ?? DateTime.now().toUtc();

    try {
      // Stop on API
      final stopped = await _api.stopTimeEntry(workspaceId, entryId);

      // If custom stop time, update it
      if (stopTime != null) {
        final updated = await _api.updateTimeEntry(
          workspaceId,
          entryId,
          {'stop': stop.toUtc().toIso8601String()},
        );
        await _saveTimeEntryToLocal(updated);
        return updated;
      }

      await _saveTimeEntryToLocal(stopped);
      return stopped;
    } on NetworkException {
      // Update locally and queue for sync
      final local = await _db.getTimeEntryById(entryId);
      if (local == null) return null;

      final duration = stop.difference(local.start).inSeconds;
      await _db.updateTimeEntry(TimeEntriesCompanion(
        id: Value(entryId),
        stop: Value(stop),
        duration: Value(duration),
        isSynced: const Value(false),
      ));

      _syncQueue.addOperation(SyncOperation(
        id: _uuid.v4(),
        type: SyncOperationType.stopTimeEntry,
        payload: {
          'workspaceId': workspaceId,
          'entryId': entryId,
          'stop': stop.toUtc().toIso8601String(),
        },
        createdAt: DateTime.now(),
      ));

      return _mapToModel(local).copyWith(stop: stop, duration: duration);
    }
  }

  // Update a time entry
  Future<model.TimeEntry?> updateTimeEntry({
    required int workspaceId,
    required int entryId,
    DateTime? start,
    DateTime? stop,
    int? projectId,
    String? description,
  }) async {
    final updates = <String, dynamic>{};

    if (start != null) updates['start'] = start.toUtc().toIso8601String();
    if (stop != null) updates['stop'] = stop.toUtc().toIso8601String();
    if (projectId != null) updates['project_id'] = projectId;
    if (description != null) updates['description'] = description;

    if (updates.isEmpty) return null;

    try {
      final updated = await _api.updateTimeEntry(workspaceId, entryId, updates);
      await _saveTimeEntryToLocal(updated);
      return updated;
    } on NetworkException {
      // Update locally and queue for sync
      final companion = TimeEntriesCompanion(
        id: Value(entryId),
        start: start != null ? Value(start) : const Value.absent(),
        stop: stop != null ? Value(stop) : const Value.absent(),
        projectId: projectId != null ? Value(projectId) : const Value.absent(),
        description: description != null ? Value(description) : const Value.absent(),
        isSynced: const Value(false),
      );

      await _db.updateTimeEntry(companion);

      _syncQueue.addOperation(SyncOperation(
        id: _uuid.v4(),
        type: SyncOperationType.updateTimeEntry,
        payload: {
          'workspaceId': workspaceId,
          'entryId': entryId,
          'updates': updates,
        },
        createdAt: DateTime.now(),
      ));

      final local = await _db.getTimeEntryById(entryId);
      if (local != null) {
        return _mapToModel(local);
      }
      return null;
    }
  }

  // Delete a time entry
  Future<bool> deleteTimeEntry({
    required int workspaceId,
    required int entryId,
  }) async {
    try {
      await _api.deleteTimeEntry(workspaceId, entryId);
      await _db.deleteTimeEntry(entryId);
      return true;
    } on NetworkException {
      // Mark for deletion and queue
      await _db.deleteTimeEntry(entryId);

      _syncQueue.addOperation(SyncOperation(
        id: _uuid.v4(),
        type: SyncOperationType.deleteTimeEntry,
        payload: {
          'workspaceId': workspaceId,
          'entryId': entryId,
        },
        createdAt: DateTime.now(),
      ));

      return true;
    }
  }

  // Split a time entry
  Future<List<model.TimeEntry>?> splitTimeEntry({
    required int workspaceId,
    required int entryId,
    required DateTime splitAt,
  }) async {
    final entry = await _db.getTimeEntryById(entryId);
    if (entry == null) return null;

    // Round split time to nearest 5 minutes
    final roundedMinutes = ((splitAt.minute / 5).round() * 5) % 60;
    final roundedSplit = DateTime(
      splitAt.year,
      splitAt.month,
      splitAt.day,
      splitAt.hour,
      roundedMinutes,
    );

    // Update first entry to end at split time
    final updated = await updateTimeEntry(
      workspaceId: workspaceId,
      entryId: entryId,
      stop: roundedSplit,
    );

    // Create second entry starting at split time
    final secondEntry = await startTimer(
      workspaceId: workspaceId,
      projectId: entry.projectId,
      description: entry.description,
      startTime: roundedSplit,
    );

    // Immediately stop the second entry at original end time
    if (entry.stop != null) {
      final stoppedSecond = await stopTimer(
        workspaceId: workspaceId,
        entryId: secondEntry.id ?? 0,
        stopTime: entry.stop,
      );
      if (updated != null && stoppedSecond != null) {
        return [updated, stoppedSecond];
      }
    }

    if (updated != null) {
      return [updated, secondEntry];
    }
    return null;
  }

  // Extend previous entry to deleted entry's end time
  Future<model.TimeEntry?> deleteAndExtendPrevious({
    required int workspaceId,
    required int entryId,
    required int previousEntryId,
  }) async {
    final entryToDelete = await _db.getTimeEntryById(entryId);
    if (entryToDelete == null) return null;

    // Delete the entry
    await deleteTimeEntry(workspaceId: workspaceId, entryId: entryId);

    // Extend previous entry to deleted entry's end time
    final extended = await updateTimeEntry(
      workspaceId: workspaceId,
      entryId: previousEntryId,
      stop: entryToDelete.stop,
    );

    return extended;
  }

  // Helper methods
  Future<void> _saveTimeEntryToLocal(model.TimeEntry entry) async {
    await _db.insertTimeEntry(TimeEntriesCompanion(
      id: entry.id != null ? Value(entry.id) : const Value.absent(),
      localId: entry.localId != null ? Value(entry.localId) : const Value.absent(),
      workspaceId: Value(entry.workspaceId),
      projectId: Value(entry.projectId),
      description: Value(entry.description),
      start: Value(entry.start),
      stop: Value(entry.stop),
      duration: Value(entry.duration),
      billable: Value(entry.billable),
      projectName: Value(entry.projectName),
      projectColor: Value(entry.projectColor),
      clientName: Value(entry.clientName),
      isSynced: Value(entry.isSynced),
    ));
  }

  Future<void> _updateLocalWithRemote(String localId, model.TimeEntry remote) async {
    await _db.updateTimeEntry(TimeEntriesCompanion(
      localId: Value(localId),
      id: Value(remote.id),
      workspaceId: Value(remote.workspaceId),
      projectId: Value(remote.projectId),
      description: Value(remote.description),
      start: Value(remote.start),
      stop: Value(remote.stop),
      duration: Value(remote.duration),
      billable: Value(remote.billable),
      projectName: Value(remote.projectName),
      projectColor: Value(remote.projectColor),
      clientName: Value(remote.clientName),
      isSynced: const Value(true),
    ));
  }

  model.TimeEntry _mapToModel(TimeEntry entry) {
    return model.TimeEntry(
      id: entry.id,
      workspaceId: entry.workspaceId,
      projectId: entry.projectId,
      description: entry.description,
      start: entry.start,
      stop: entry.stop,
      duration: entry.duration,
      billable: entry.billable,
      projectName: entry.projectName,
      projectColor: entry.projectColor,
      clientName: entry.clientName,
      isSynced: entry.isSynced,
      localId: entry.localId,
    );
  }
}
