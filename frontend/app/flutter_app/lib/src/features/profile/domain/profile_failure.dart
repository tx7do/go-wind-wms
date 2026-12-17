/// 用户资料领域失败类型。
///
/// 由 data 层 [ProfileRepositoryImpl] 根据 [ApiException] 的分类映射产生。
sealed class ProfileFailure implements Exception {
  const ProfileFailure();
}

/// 凭证/会话问题（401 / 403-鉴权拒绝）。
final class ProfileUnauthorizedFailure extends ProfileFailure {
  const ProfileUnauthorizedFailure();
}

/// 业务校验失败（409-CONFLICT / 400-BAD_REQUEST）：
/// 旧密码错误、验证码错误/过期、字段校验不过等。
final class ProfileInvalidInputFailure extends ProfileFailure {
  const ProfileInvalidInputFailure();
}

/// 未找到（404）。
final class ProfileNotFoundFailure extends ProfileFailure {
  const ProfileNotFoundFailure();
}

/// 网络或服务端错误（5xx / 连接失败 / 超时）。
final class ProfileNetworkFailure extends ProfileFailure {
  const ProfileNetworkFailure();
}

/// 未分类错误。
final class ProfileUnknownFailure extends ProfileFailure {
  const ProfileUnknownFailure();
}
