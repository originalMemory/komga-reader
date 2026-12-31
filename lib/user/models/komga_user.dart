import 'package:json_annotation/json_annotation.dart';
import 'package:equatable/equatable.dart';

part 'komga_user.g.dart';

@JsonSerializable()
class KomgaUser extends Equatable {
  final String id;
  final String email;
  final List<String> roles;

  bool get isAdmin => roles.contains('ADMIN');

  const KomgaUser({
    required this.id,
    required this.email,
    required this.roles,
  });

  factory KomgaUser.fromJson(Map<String, dynamic> json) => _$KomgaUserFromJson(json);

  Map<String, dynamic> toJson() => _$KomgaUserToJson(this);

  @override
  List<Object?> get props => [id, email, roles];
}
