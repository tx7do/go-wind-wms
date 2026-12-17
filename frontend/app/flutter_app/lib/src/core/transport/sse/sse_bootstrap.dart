import 'package:get_it/get_it.dart' show GetIt;

import 'package:go_wind_wms/src/core/logic/approval_badge/approval_badge_cubit.dart'
    show ApprovalBadgeCubit, notifyApprovalRefresh;
import 'package:go_wind_wms/src/core/repositories/user_auth_cache.dart'
    show UserAuthCache;
import 'package:go_wind_wms/src/core/transport/sse/sse_client.dart'
    show SseClient;

/// SSE 生命周期与业务事件接线。
///
/// - 登录态变化驱动连接/断开（[UserAuthCache.loginStateNotifier]）；
/// - `approval` / `notification` 事件 → 红点刷新 + 审批列表刷新信号；
/// - token 刷新后由 [SessionManager] 触发 [SseClient.reconnect] 换新凭证；
/// - 兜底：60s 前台轮询（[ApprovalBadgeCubit.startFallbackPolling]）。
void initSse() {
  final getIt = GetIt.instance;
  final sse = getIt<SseClient>();
  final badge = getIt<ApprovalBadgeCubit>();
  final cache = getIt<UserAuthCache>();

  sse.on('approval', (_) {
    badge.refresh();
    notifyApprovalRefresh();
  });
  sse.on('notification', (_) {
    badge.refresh();
    notifyApprovalRefresh();
  });

  void syncWithLoginState() {
    if (cache.hasLogin) {
      sse.reconnect();
      badge.refresh();
      badge.startFallbackPolling();
    } else {
      badge.stopFallbackPolling();
      sse.close();
    }
  }

  cache.loginStateNotifier.addListener(syncWithLoginState);
  // 启动时按当前登录态对齐一次。
  syncWithLoginState();
}
