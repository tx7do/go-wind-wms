import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:go_wind_wms/src/features/approval/domain/approval_models.dart';
import 'package:go_wind_wms/src/features/approval/domain/approval_repository.dart';

/// 全局刷新信号：SSE 审批事件到达时 +1，审批列表页监听后重拉列表
/// （审批页 cubit 是 per-branch 的，跨页通知经信号量解耦）。
final ValueNotifier<int> approvalRefreshSignal = ValueNotifier<int>(0);

void notifyApprovalRefresh() => approvalRefreshSignal.value++;

/// 审批待办红点状态。
sealed class ApprovalBadgeState {
  const ApprovalBadgeState();
}

/// 初始（未拉取）。
final class ApprovalBadgeInitial extends ApprovalBadgeState {
  const ApprovalBadgeInitial();
}

/// 待办数就绪。
final class ApprovalBadgeReady extends ApprovalBadgeState {
  final int count;

  const ApprovalBadgeReady(this.count);
}

/// 全局审批待办数红点视图模型（GetIt 单例，跨 shell/页面共享）。
///
/// 数据源：审批列表 PENDING 过滤。刷新时机：登录后、SSE approval 事件、
/// App resume、60s 前台轮询兜底。
class ApprovalBadgeCubit extends Cubit<ApprovalBadgeState> {
  final ApprovalRepository _repository;

  /// 兜底轮询周期：SSE 未连接/后端未发布事件时保证红点最终一致。
  static const Duration pollInterval = Duration(seconds: 60);

  Timer? _pollTimer;

  ApprovalBadgeCubit(this._repository) : super(const ApprovalBadgeInitial());

  Future<void> refresh() async {
    try {
      final items = await _repository.listRequests(ApprovalFilter.pending);
      final count = items.where((r) => r.status == 'PENDING').length;
      if (!isClosed) emit(ApprovalBadgeReady(count));
    } on Object {
      // 红点拉取失败保持原状（不打断主流程，轮询/SSE 会再次触发）。
    }
  }

  /// 启动前台轮询兜底（幂等）。
  void startFallbackPolling() {
    _pollTimer ??= Timer.periodic(pollInterval, (_) => refresh());
  }

  void stopFallbackPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  @override
  Future<void> close() async {
    stopFallbackPolling();
    return super.close();
  }
}
