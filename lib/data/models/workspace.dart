import 'package:equatable/equatable.dart';

class Workspace extends Equatable {
  final int id;
  final String name;
  final bool premium;
  final bool admin;
  final String? defaultCurrency;

  const Workspace({
    required this.id,
    required this.name,
    this.premium = false,
    this.admin = false,
    this.defaultCurrency,
  });

  Workspace copyWith({
    int? id,
    String? name,
    bool? premium,
    bool? admin,
    String? defaultCurrency,
  }) {
    return Workspace(
      id: id ?? this.id,
      name: name ?? this.name,
      premium: premium ?? this.premium,
      admin: admin ?? this.admin,
      defaultCurrency: defaultCurrency ?? this.defaultCurrency,
    );
  }

  factory Workspace.fromJson(Map<String, dynamic> json) {
    return Workspace(
      id: json['id'] as int,
      name: json['name'] as String,
      premium: json['premium'] as bool? ?? false,
      admin: json['admin'] as bool? ?? false,
      defaultCurrency: json['default_currency'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'premium': premium,
      'admin': admin,
      if (defaultCurrency != null) 'default_currency': defaultCurrency,
    };
  }

  @override
  List<Object?> get props => [id, name, premium, admin, defaultCurrency];
}
