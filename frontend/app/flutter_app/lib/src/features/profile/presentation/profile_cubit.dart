import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:go_wind_wms/generated/api/app/service/v1/index.dart'
    show IdentityServiceV1User$Gender;
import 'package:go_wind_wms/src/features/auth/domain/auth_repository.dart';
import 'package:go_wind_wms/src/features/profile/domain/profile_failure.dart';
import 'package:go_wind_wms/src/features/profile/domain/profile_repository.dart';
import 'package:go_wind_wms/src/features/profile/presentation/profile_state.dart';

/// 个人中心视图模型。
///
/// 读：[load]。写（成功后均回读资料刷新）：[updateNickname] /
/// [updateGender] / [uploadAvatar] / [deleteAvatar] / [changePassword] /
/// [sendContactCode] / [bindContact]。会话：[logout]。
/// 失败统一转 Ready.message 或 [ProfileFailureState]（i18n 键），不抛异常。
class ProfileCubit extends Cubit<ProfileState> {
  final ProfileRepository _repository;
  final AuthRepository _authRepository;

  ProfileCubit(this._repository, this._authRepository)
      : super(const ProfileLoading());

  Future<void> load() async {
    emit(const ProfileLoading());
    try {
      final info = await _repository.getMe();
      if (!isClosed) emit(ProfileReady(info: info));
    } on ProfileFailure catch (e) {
      if (!isClosed) emit(ProfileFailureState(_messageOf(e)));
    }
  }

  Future<bool> updateNickname(String nickname) async {
    return _write(() => _repository.updateProfile(nickname: nickname),
        successMessage: 'profileSaved');
  }

  Future<bool> updateGender(IdentityServiceV1User$Gender gender) async {
    return _write(() => _repository.updateProfile(gender: gender),
        successMessage: 'profileSaved');
  }

  /// 相机/相册图片（base64）上传为头像；成功后回读展示新 URL。
  Future<bool> uploadAvatar(String imageBase64) async {
    return _write(() => _repository.uploadAvatar(imageBase64),
        successMessage: 'profileSaved');
  }

  Future<bool> deleteAvatar() async {
    return _write(_repository.deleteAvatar, successMessage: 'profileSaved');
  }

  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    return _write(
      () => _repository.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
      ),
      successMessage: 'profilePasswordChanged',
    );
  }

  /// 发送验证码（手机号或邮箱，邮箱按 @ 识别）。
  Future<bool> sendContactCode(String phoneOrEmail) async {
    final isEmail = phoneOrEmail.contains('@');
    return _write(
      () => _repository.sendContactCode(
        phone: isEmail ? null : phoneOrEmail,
        email: isEmail ? phoneOrEmail : null,
      ),
      successMessage: 'profileCodeSent',
    );
  }

  Future<bool> bindContact({
    required String phoneOrEmail,
    required String code,
  }) async {
    return _write(
      () => _repository.bindContact(
        phoneOrEmail: phoneOrEmail,
        code: code,
      ),
      successMessage: 'profileContactBound',
    );
  }

  /// 登出：尽力通知服务端 + 清本地缓存；路由守卫随即重定向登录页。
  Future<void> logout() async {
    await _authRepository.logout();
  }

  void clearMessage() {
    final s = state;
    if (s is! ProfileReady) return;
    emit(s.copyWith(message: null));
  }

  /// 通用写操作包装：置 busy → 调仓储 → 回读资料 → 发提示键；
  /// 失败恢复 busy 并发失败提示键。返回是否成功。
  Future<bool> _write(
    Future<Object?> Function() action, {
    required String successMessage,
  }) async {
    final s = state;
    if (s is! ProfileReady || s.busy) return false;
    emit(s.copyWith(busy: true, message: null));
    try {
      await action();
      final info = await _repository.getMe();
      if (!isClosed) {
        emit((state as ProfileReady).copyWith(
          info: info,
          busy: false,
          message: successMessage,
        ));
      }
      return true;
    } on ProfileFailure catch (e) {
      if (!isClosed) {
        emit(
          (state as ProfileReady).copyWith(
            busy: false,
            message: _messageOf(e),
          ),
        );
      }
      return false;
    }
  }

  String _messageOf(ProfileFailure e) {
    if (e is ProfileInvalidInputFailure) return 'profileInvalidInput';
    if (e is ProfileUnauthorizedFailure) return 'profileUnauthorized';
    if (e is ProfileNetworkFailure) return 'profileNetwork';
    return 'profileUpdateFailed';
  }
}
