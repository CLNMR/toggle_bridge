import 'package:equatable/equatable.dart';

class TimeEntry extends Equatable {
  final int? id;
  final int workspaceId;
  final int? projectId;
  final String? description;
  final DateTime start;
  final DateTime? stop;
  final int duration; // Negative for running entries
  final List<int>? tagIds;
  final bool billable;
  final String? projectName;
  final String? projectColor;
  final String? clientName;
  final bool isSynced;
  final String? localId; // For offline-created entries

  const TimeEntry({
    this.id,
    required this.workspaceId,
    this.projectId,
    this.description,
    required this.start,
    this.stop,
    required this.duration,
    this.tagIds,
    this.billable = false,
    this.projectName,
    this.projectColor,
    this.clientName,
    this.isSynced = true,
    this.localId,
  });

  bool get isRunning => duration < 0 || stop == null;

  Duration get elapsed {
    if (isRunning) {
      return DateTime.now().toUtc().difference(start);
    }
    return Duration(seconds: duration);
  }

  TimeEntry copyWith({
    int? id,
    int? workspaceId,
    int? projectId,
    String? description,
    DateTime? start,
    DateTime? stop,
    int? duration,
    List<int>? tagIds,
    bool? billable,
    String? projectName,
    String? projectColor,
    String? clientName,
    bool? isSynced,
    String? localId,
  }) {
    return TimeEntry(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      projectId: projectId ?? this.projectId,
      description: description ?? this.description,
      start: start ?? this.start,
      stop: stop ?? this.stop,
      duration: duration ?? this.duration,
      tagIds: tagIds ?? this.tagIds,
      billable: billable ?? this.billable,
      projectName: projectName ?? this.projectName,
      projectColor: projectColor ?? this.projectColor,
      clientName: clientName ?? this.clientName,
      isSynced: isSynced ?? this.isSynced,
      localId: localId ?? this.localId,
    );
  }

  factory TimeEntry.fromJson(Map<String, dynamic> json) {
    return TimeEntry(
      id: json['id'] as int?,
      workspaceId: json['workspace_id'] as int? ?? json['wid'] as int,
      projectId: json['project_id'] as int? ?? json['pid'] as int?,
      description: json['description'] as String?,
      start: DateTime.parse(json['start'] as String),
      stop: json['stop'] != null ? DateTime.parse(json['stop'] as String) : null,
      duration: json['duration'] as int,
      tagIds: json['tag_ids'] != null
          ? List<int>.from(json['tag_ids'] as List)
          : null,
      billable: json['billable'] as bool? ?? false,
      projectName: json['project_name'] as String?,
      projectColor: json['project_color'] as String?,
      clientName: json['client_name'] as String?,
      isSynced: true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'workspace_id': workspaceId,
      if (projectId != null) 'project_id': projectId,
      if (description != null && description!.isNotEmpty) 'description': description,
      'start': start.toUtc().toIso8601String(),
      if (stop != null) 'stop': stop!.toUtc().toIso8601String(),
      'duration': duration,
      if (tagIds != null) 'tag_ids': tagIds,
      'billable': billable,
      'created_with': 'ToggleBridge',
    };
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'workspace_id': workspaceId,
      if (projectId != null) 'project_id': projectId,
      if (description != null && description!.isNotEmpty) 'description': description,
      'start': start.toUtc().toIso8601String(),
      'duration': -1, // Running entry
      if (tagIds != null) 'tag_ids': tagIds,
      'billable': billable,
      'created_with': 'ToggleBridge',
    };
  }

  @override
  List<Object?> get props => [
        id,
        workspaceId,
        projectId,
        description,
        start,
        stop,
        duration,
        tagIds,
        billable,
        localId,
      ];
}
