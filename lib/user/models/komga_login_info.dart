import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'komga_login_info.g.dart';

@JsonSerializable()
class KomgaLoginInfo extends Equatable {
  final String baseUrl;
  final String username;

  const KomgaLoginInfo({required this.baseUrl, required this.username});

  factory KomgaLoginInfo.fromJson(Map<String, dynamic> json) => _$KomgaLoginInfoFromJson(json);
  Map<String, dynamic> toJson() => _$KomgaLoginInfoToJson(this);

  @override
  List<Object?> get props => [baseUrl, username];
}
