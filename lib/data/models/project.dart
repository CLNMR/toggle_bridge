import 'package:equatable/equatable.dart';

class Project extends Equatable {
  final int id;
  final int workspaceId;
  final String name;
  final String? color;
  final int? clientId;
  final String? clientName;
  final bool active;
  final bool billable;
  final bool isFavorite;
  final int? sortOrder;

  const Project({
    required this.id,
    required this.workspaceId,
    required this.name,
    this.color,
    this.clientId,
    this.clientName,
    this.active = true,
    this.billable = false,
    this.isFavorite = false,
    this.sortOrder,
  });

  Project copyWith({
    int? id,
    int? workspaceId,
    String? name,
    String? color,
    int? clientId,
    String? clientName,
    bool? active,
    bool? billable,
    bool? isFavorite,
    int? sortOrder,
  }) {
    return Project(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      name: name ?? this.name,
      color: color ?? this.color,
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      active: active ?? this.active,
      billable: billable ?? this.billable,
      isFavorite: isFavorite ?? this.isFavorite,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  factory Project.fromJson(Map<String, dynamic> json) {
    return Project(
      id: json['id'] as int,
      workspaceId: json['workspace_id'] as int? ?? json['wid'] as int,
      name: json['name'] as String,
      color: json['color'] as String?,
      clientId: json['client_id'] as int? ?? json['cid'] as int?,
      clientName: json['client_name'] as String?,
      active: json['active'] as bool? ?? true,
      billable: json['billable'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'workspace_id': workspaceId,
      'name': name,
      if (color != null) 'color': color,
      if (clientId != null) 'client_id': clientId,
      'active': active,
      'billable': billable,
    };
  }

  String get displayName {
    if (clientName != null && clientName!.isNotEmpty) {
      return '$clientName - $name';
    }
    return name;
  }

  @override
  List<Object?> get props => [
        id,
        workspaceId,
        name,
        color,
        clientId,
        clientName,
        active,
        billable,
        isFavorite,
        sortOrder,
      ];
}
