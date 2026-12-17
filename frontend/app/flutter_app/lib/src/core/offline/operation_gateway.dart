import 'package:get_it/get_it.dart' show GetIt;

import 'package:go_wind_wms/src/core/offline/outbox_flusher.dart'
    show OutboxFlusher;
import 'package:go_wind_wms/src/core/offline/outbox_repository.dart'
    show OutboxOpType, OutboxRepository;
import 'package:go_wind_wms/src/core/offline/outbox_sync_manager.dart'
    show OutboxSyncManager;

/// 写操作统一出口：在线优先，仅网络类失败时入离线队列。
///
/// [run] 直接执行 [action]；抛出网络类异常（各 feature 的 NetworkFailure，
/// 由 [OutboxFlusher.isNetworkError] 判定）→ 以 [opType]/[payload] 入队，
/// 返回 [GatewayResult.queued]；其他异常原样上抛（由 cubit 的失败态处理）。
enum GatewayResult {
  /// 已在线完成。
  done,

  /// 已入离线队列，待网络恢复重放。
  queued,
}

class OperationGateway {
  final OutboxRepository _outbox;

  OperationGateway(this._outbox);

  /// 入队后通知调度器尽快重放（有网时不必等连接恢复事件）。
  OutboxSyncManager? get _sync {
    if (!GetIt.instance.isRegistered<OutboxSyncManager>()) return null;
    return GetIt.instance<OutboxSyncManager>();
  }

  Future<GatewayResult> run({
    required OutboxOpType opType,
    required Map<String, dynamic> payload,
    required Future<void> Function() action,
  }) async {
    try {
      await action();
      return GatewayResult.done;
    } on Object catch (e) {
      if (!OutboxFlusher.isNetworkError(e)) rethrow;
      // 入队即可；重放由连接恢复 / resume / 手动触发（flusher 统一调度）。
      await _outbox.enqueue(opType, payload);
      _sync?.nudge();
      return GatewayResult.queued;
    }
  }
}

/// 供 [init] 注册时构造。
OperationGateway createOperationGateway() {
  return OperationGateway(GetIt.instance<OutboxRepository>());
}
