import 'package:dio/dio.dart' show DioException;
import 'package:get_it/get_it.dart' show GetIt;

import 'package:go_wind_wms/generated/api/app/service/v1/index.dart'
    show
        ApiClient,
        IdentityServiceV1BindContactRequest,
        IdentityServiceV1BindEmailRequest,
        IdentityServiceV1BindPhoneRequest,
        IdentityServiceV1ChangePasswordRequest,
        IdentityServiceV1EmailVerification,
        IdentityServiceV1PhoneVerification,
        IdentityServiceV1UpdateUserRequest,
        IdentityServiceV1UploadAvatarRequest,
        IdentityServiceV1User,
        IdentityServiceV1User$Gender,
        IdentityServiceV1VerifyContactRequest;
import 'package:go_wind_wms/src/core/transport/http/api_exception.dart'
    show ApiException, ApiExceptionCategory;
import 'package:go_wind_wms/src/features/profile/domain/profile_failure.dart';
import 'package:go_wind_wms/src/features/profile/domain/profile_models.dart';
import 'package:go_wind_wms/src/features/profile/domain/profile_repository.dart';

/// [ProfileRepository] 的 data 层实现。
///
/// 职责：调用生成的 `UserProfileServiceClient`（`/app/v1/me` 系列），
/// 将响应映射为领域模型；将传输层 [DioException]（已由统一拦截器封装为
/// [ApiException]）映射为 [ProfileFailure] 子类抛出。
class ProfileRepositoryImpl implements ProfileRepository {
  final ApiClient _api;

  ProfileRepositoryImpl(this._api);

  @override
  Future<ProfileInfo> getMe() async {
    try {
      final dto = await _api.userProfileService.getUser(const {});
      return ProfileInfo.fromDto(dto);
    } on DioException catch (e) {
      throw _toFailure(e);
    }
  }

  @override
  Future<void> updateProfile({
    String? nickname,
    IdentityServiceV1User$Gender? gender,
  }) async {
    try {
      final me = await getMe();
      // update_mask 限定字段，避免整对象覆盖回写引入并发踩踏；
      // null=不修改该字段（SECRET 是真实枚举值，可显式设置）。
      final mask = <String>[
        if (nickname != null) 'nickname',
        if (gender != null) 'gender',
      ];
      if (mask.isEmpty) return;
      await _api.userProfileService.updateUser(
        IdentityServiceV1UpdateUserRequest(
          id: '${me.id}',
          data: IdentityServiceV1User(
            id: '${me.id}',
            nickname: nickname ?? me.nickname,
            gender: gender ?? me.gender,
          ),
          updateMask: mask.join(','),
        ),
      );
    } on DioException catch (e) {
      throw _toFailure(e);
    }
  }

  @override
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      await _api.userProfileService.changePassword(
        IdentityServiceV1ChangePasswordRequest(
          oldPassword: oldPassword,
          newPassword: newPassword,
        ),
      );
    } on DioException catch (e) {
      throw _toFailure(e);
    }
  }

  @override
  Future<String> uploadAvatar(String imageBase64) async {
    try {
      final resp = await _api.userProfileService.uploadAvatar(
        IdentityServiceV1UploadAvatarRequest(imageBase64: imageBase64),
      );
      return resp.url ?? '';
    } on DioException catch (e) {
      throw _toFailure(e);
    }
  }

  @override
  Future<void> deleteAvatar() async {
    try {
      await _api.userProfileService.deleteAvatar(const {});
    } on DioException catch (e) {
      throw _toFailure(e);
    }
  }

  @override
  Future<void> sendContactCode({String? phone, String? email}) async {
    try {
      // VerifyContact：向手机/邮箱发送验证码并建立校验会话。
      await _api.userProfileService.verifyContact(
        IdentityServiceV1VerifyContactRequest(
          phone: phone == null
              ? null
              : IdentityServiceV1PhoneVerification(phone: phone, code: ''),
          email: email == null
              ? null
              : IdentityServiceV1EmailVerification(email: email, code: ''),
        ),
      );
    } on DioException catch (e) {
      throw _toFailure(e);
    }
  }

  @override
  Future<void> bindContact({
    required String phoneOrEmail,
    required String code,
  }) async {
    try {
      final isEmail = phoneOrEmail.contains('@');
      await _api.userProfileService.bindContact(
        IdentityServiceV1BindContactRequest(
          phone: isEmail
              ? null
              : IdentityServiceV1BindPhoneRequest(
                  phone: phoneOrEmail,
                  code: code,
                ),
          email: isEmail
              ? IdentityServiceV1BindEmailRequest(
                  email: phoneOrEmail,
                  verificationCode: code,
                )
              : null,
        ),
      );
    } on DioException catch (e) {
      throw _toFailure(e);
    }
  }

  /// 将传输层 [DioException]（经统一拦截器封装）映射为领域 [ProfileFailure]。
  ProfileFailure _toFailure(DioException e) {
    final api = ApiException.fromDioError(e);
    switch (api.category) {
      case ApiExceptionCategory.auth:
        return const ProfileUnauthorizedFailure();
      case ApiExceptionCategory.business:
        if (e.response?.statusCode == 404) {
          return const ProfileNotFoundFailure();
        }
        return const ProfileInvalidInputFailure();
      case ApiExceptionCategory.server:
      case ApiExceptionCategory.network:
        return const ProfileNetworkFailure();
      case ApiExceptionCategory.unknown:
        return const ProfileUnknownFailure();
    }
  }
}

/// 供 [init.dart] 注册时构造 [ProfileRepositoryImpl]。
ProfileRepositoryImpl createProfileRepositoryImpl() {
  return ProfileRepositoryImpl(GetIt.instance<ApiClient>());
}
