import 'package:equatable/equatable.dart';

class Client extends Equatable {
  final int id;
  final int workspaceId;
  final String name;
  final bool archived;

  const Client({
    required this.id,
    required this.workspaceId,
    required this.name,
    this.archived = false,
  });

  Client copyWith({
    int? id,
    int? workspaceId,
    String? name,
    bool? archived,
  }) {
    return Client(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      name: name ?? this.name,
      archived: archived ?? this.archived,
    );
  }

  factory Client.fromJson(Map<String, dynamic> json) {
    return Client(
      id: json['id'] as int,
      workspaceId: json['workspace_id'] as int? ?? json['wid'] as int,
      name: json['name'] as String,
      archived: json['archived'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'workspace_id': workspaceId,
      'name': name,
      'archived': archived,
    };
  }

  @override
  List<Object?> get props => [id, workspaceId, name, archived];
}
