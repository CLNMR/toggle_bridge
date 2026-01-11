import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'database.g.dart';

// Tables
class TimeEntries extends Table {
  IntColumn get id => integer().nullable()();
  TextColumn get localId => text().nullable()();
  IntColumn get workspaceId => integer()();
  IntColumn get projectId => integer().nullable()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get start => dateTime()();
  DateTimeColumn get stop => dateTime().nullable()();
  IntColumn get duration => integer()();
  TextColumn get tagIds => text().nullable()(); // JSON array
  BoolColumn get billable => boolean().withDefault(const Constant(false))();
  TextColumn get projectName => text().nullable()();
  TextColumn get projectColor => text().nullable()();
  TextColumn get clientName => text().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id, localId};
}

class Projects extends Table {
  IntColumn get id => integer()();
  IntColumn get workspaceId => integer()();
  TextColumn get name => text()();
  TextColumn get color => text().nullable()();
  IntColumn get clientId => integer().nullable()();
  TextColumn get clientName => text().nullable()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  BoolColumn get billable => boolean().withDefault(const Constant(false))();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class Clients extends Table {
  IntColumn get id => integer()();
  IntColumn get workspaceId => integer()();
  TextColumn get name => text()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Workspaces extends Table {
  IntColumn get id => integer()();
  TextColumn get name => text()();
  BoolColumn get premium => boolean().withDefault(const Constant(false))();
  BoolColumn get admin => boolean().withDefault(const Constant(false))();
  TextColumn get defaultCurrency => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [TimeEntries, Projects, Clients, Workspaces])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        // Handle future migrations here
      },
    );
  }

  // Time Entry operations
  Future<List<TimeEntry>> getAllTimeEntries() => select(timeEntries).get();

  Future<List<TimeEntry>> getTimeEntriesForDate(DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return (select(timeEntries)
          ..where((t) => t.start.isBiggerOrEqualValue(startOfDay) &
              t.start.isSmallerThanValue(endOfDay))
          ..orderBy([(t) => OrderingTerm.asc(t.start)]))
        .get();
  }

  Future<TimeEntry?> getCurrentTimeEntry() {
    return (select(timeEntries)
          ..where((t) => t.duration.isSmallerThanValue(0))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<TimeEntry?> getTimeEntryById(int id) {
    return (select(timeEntries)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<TimeEntry?> getTimeEntryByLocalId(String localId) {
    return (select(timeEntries)..where((t) => t.localId.equals(localId)))
        .getSingleOrNull();
  }

  Future<int> insertTimeEntry(TimeEntriesCompanion entry) {
    return into(timeEntries).insert(entry);
  }

  Future<bool> updateTimeEntry(TimeEntriesCompanion entry) {
    if (entry.id.present && entry.id.value != null) {
      return (update(timeEntries)..where((t) => t.id.equals(entry.id.value!)))
          .write(entry)
          .then((rows) => rows > 0);
    } else if (entry.localId.present && entry.localId.value != null) {
      return (update(timeEntries)
            ..where((t) => t.localId.equals(entry.localId.value!)))
          .write(entry)
          .then((rows) => rows > 0);
    }
    return Future.value(false);
  }

  Future<int> deleteTimeEntry(int id) {
    return (delete(timeEntries)..where((t) => t.id.equals(id))).go();
  }

  Future<int> deleteTimeEntryByLocalId(String localId) {
    return (delete(timeEntries)..where((t) => t.localId.equals(localId))).go();
  }

  Future<List<TimeEntry>> getUnsyncedTimeEntries() {
    return (select(timeEntries)..where((t) => t.isSynced.equals(false))).get();
  }

  // Project operations
  Future<List<Project>> getAllProjects() => select(projects).get();

  Future<List<Project>> getActiveProjects() {
    return (select(projects)..where((p) => p.active.equals(true))).get();
  }

  Future<List<Project>> getFavoriteProjects() {
    return (select(projects)
          ..where((p) => p.isFavorite.equals(true))
          ..orderBy([(p) => OrderingTerm.asc(p.sortOrder)]))
        .get();
  }

  Future<Project?> getProjectById(int id) {
    return (select(projects)..where((p) => p.id.equals(id))).getSingleOrNull();
  }

  Future<int> insertProject(ProjectsCompanion project) {
    return into(projects).insert(project, mode: InsertMode.insertOrReplace);
  }

  Future<bool> updateProject(ProjectsCompanion project) {
    return (update(projects)..where((p) => p.id.equals(project.id.value)))
        .write(project)
        .then((rows) => rows > 0);
  }

  Future<void> insertOrUpdateProjects(List<ProjectsCompanion> projectList) async {
    await batch((batch) {
      batch.insertAllOnConflictUpdate(projects, projectList);
    });
  }

  Future<int> deleteAllProjects() => delete(projects).go();

  // Client operations
  Future<List<Client>> getAllClients() => select(clients).get();

  Future<Client?> getClientById(int id) {
    return (select(clients)..where((c) => c.id.equals(id))).getSingleOrNull();
  }

  Future<int> insertClient(ClientsCompanion client) {
    return into(clients).insert(client, mode: InsertMode.insertOrReplace);
  }

  Future<void> insertOrUpdateClients(List<ClientsCompanion> clientList) async {
    await batch((batch) {
      batch.insertAllOnConflictUpdate(clients, clientList);
    });
  }

  // Workspace operations
  Future<List<Workspace>> getAllWorkspaces() => select(workspaces).get();

  Future<Workspace?> getWorkspaceById(int id) {
    return (select(workspaces)..where((w) => w.id.equals(id))).getSingleOrNull();
  }

  Future<int> insertWorkspace(WorkspacesCompanion workspace) {
    return into(workspaces).insert(workspace, mode: InsertMode.insertOrReplace);
  }

  Future<void> insertOrUpdateWorkspaces(List<WorkspacesCompanion> workspaceList) async {
    await batch((batch) {
      batch.insertAllOnConflictUpdate(workspaces, workspaceList);
    });
  }

  // Clear all data
  Future<void> clearAllData() async {
    await delete(timeEntries).go();
    await delete(projects).go();
    await delete(clients).go();
    await delete(workspaces).go();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'toggle_bridge.db'));
    return NativeDatabase.createInBackground(file);
  });
}

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});
