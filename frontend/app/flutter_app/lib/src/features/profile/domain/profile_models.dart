import 'package:go_wind_wms/src/core/utilities/convert.dart';
import 'package:go_wind_wms/generated/api/app/service/v1/index.dart'
    show IdentityServiceV1User, IdentityServiceV1User$Gender;

/// 当前登录用户资料（`/app/v1/me` 只读视图）。
///
/// 纯 Dart 值对象；由 data 层从生成的 identity User DTO 映射而来。
class ProfileInfo {
  final int id;
  final String username;
  final String? nickname;
  final String? realname;
  final String? avatar;
  final String? mobile;
  final String? email;
  final IdentityServiceV1User$Gender? gender;
  final String? tenantName;
  final String? orgUnitName;
  final List<String> positionNames;
  final List<String> roleNames;
  final String? lastLoginAt;

  const ProfileInfo({
    required this.id,
    required this.username,
    this.nickname,
    this.realname,
    this.avatar,
    this.mobile,
    this.email,
    this.gender,
    this.tenantName,
    this.orgUnitName,
    this.positionNames = const [],
    this.roleNames = const [],
    this.lastLoginAt,
  });

  factory ProfileInfo.fromDto(IdentityServiceV1User dto) {
    return ProfileInfo(
      id: parseInt64(dto.id),
      username: dto.username ?? '',
      nickname: dto.nickname,
      realname: dto.realname,
      avatar: dto.avatar,
      mobile: dto.mobile,
      email: dto.email,
      gender: dto.gender,
      tenantName: dto.tenantName,
      orgUnitName: dto.orgUnitName,
      positionNames: dto.positionNames ?? const [],
      roleNames: dto.roleNames ?? const [],
      lastLoginAt: dto.lastLoginAt,
    );
  }

  /// 展示名：昵称 → 姓名 → 用户名。
  String get displayName {
    final n = (nickname?.isNotEmpty ?? false)
        ? nickname
        : ((realname?.isNotEmpty ?? false) ? realname : username);
    return n ?? username;
  }
}
