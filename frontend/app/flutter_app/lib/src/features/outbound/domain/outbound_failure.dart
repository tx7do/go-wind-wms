/// 出库（拣货单）领域失败类型。
///
/// 由 data 层 [OutboundRepositoryImpl] 根据 [ApiException] 的分类映射产生。
sealed class OutboundFailure implements Exception {
  const OutboundFailure();
}

/// 凭证/会话问题（401 / 403-鉴权拒绝）。
final class OutboundUnauthorizedFailure extends OutboundFailure {
  const OutboundUnauthorizedFailure();
}

/// 业务校验失败（409-CONFLICT / 400-BAD_REQUEST）：
/// 状态机非法流转、FEFO 库存不足等。
final class OutboundInvalidInputFailure extends OutboundFailure {
  const OutboundInvalidInputFailure();
}

/// 未找到（404）：拣货单号不存在。
final class OutboundNotFoundFailure extends OutboundFailure {
  const OutboundNotFoundFailure();
}

/// 网络或服务端错误（5xx / 连接失败 / 超时）。
final class OutboundNetworkFailure extends OutboundFailure {
  const OutboundNetworkFailure();
}

/// 未分类错误。
final class OutboundUnknownFailure extends OutboundFailure {
  const OutboundUnknownFailure();
}
