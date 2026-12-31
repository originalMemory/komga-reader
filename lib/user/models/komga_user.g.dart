// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'komga_user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

KomgaUser _$KomgaUserFromJson(Map<String, dynamic> json) => KomgaUser(
  id: json['id'] as String,
  email: json['email'] as String,
  roles: (json['roles'] as List<dynamic>).map((e) => e as String).toList(),
);

Map<String, dynamic> _$KomgaUserToJson(KomgaUser instance) => <String, dynamic>{
  'id': instance.id,
  'email': instance.email,
  'roles': instance.roles,
};
