import 'package:go_wind_wms/src/features/profile/domain/profile_models.dart';

/// 个人中心视图状态。
sealed class ProfileState {
  const ProfileState();
}

/// 加载中。
final class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

/// 资料就绪。
///
/// - [busy]：任一写操作进行中（禁用按钮防双击）。
/// - [message]：一次性 i18n 提示键，页面消费后调 [ProfileCubit.clearMessage]。
final class ProfileReady extends ProfileState {
  final ProfileInfo info;
  final bool busy;
  final String? message;

  const ProfileReady({
    required this.info,
    this.busy = false,
    this.message,
  });

  ProfileReady copyWith({
    ProfileInfo? info,
    bool? busy,
    String? message,
  }) {
    return ProfileReady(
      info: info ?? this.info,
      busy: busy ?? this.busy,
      message: message,
    );
  }
}

/// 加载失败（首次拉取失败，可重试），message 为 i18n 键。
final class ProfileFailureState extends ProfileState {
  final String message;

  const ProfileFailureState(this.message);
}
