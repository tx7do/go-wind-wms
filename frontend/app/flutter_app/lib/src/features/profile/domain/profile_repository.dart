import 'package:go_wind_wms/generated/api/app/service/v1/index.dart'
    show IdentityServiceV1User$Gender;
import 'package:go_wind_wms/src/features/profile/domain/profile_models.dart';

/// 用户资料仓储抽象。
///
/// presentation 层仅依赖本接口；实现见 data 层 [ProfileRepositoryImpl]。
/// 对应 app BFF `/app/v1/me` 系列接口（UserProfileServiceClient）。
abstract class ProfileRepository {
  /// 当前登录用户资料。
  Future<ProfileInfo> getMe();

  /// 修改展示字段（昵称/性别），update_mask 限定字段。
  Future<void> updateProfile({
    String? nickname,
    IdentityServiceV1User$Gender? gender,
  });

  /// 修改密码（旧密码校验由服务端）。
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  });

  /// 上传头像（相机/相册图片转 base64），返回落 MinIO 后的 URL。
  Future<String> uploadAvatar(String imageBase64);

  /// 删除头像（清空 user.avatar）。
  Future<void> deleteAvatar();

  /// 发送验证码并建立绑定会话（手机/邮箱）。
  Future<void> sendContactCode({String? phone, String? email});

  /// 校验验证码并写入联系方式。
  Future<void> bindContact({
    required String phoneOrEmail,
    required String code,
  });
}
