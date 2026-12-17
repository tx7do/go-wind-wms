import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/widgets.dart'
    show AppLifecycleState, WidgetsBinding, WidgetsBindingObserver;
import 'package:get_it/get_it.dart' show GetIt;

import 'package:go_wind_wms/src/core/offline/outbox_flusher.dart'
    show OutboxFlusher;
import 'package:go_wind_wms/src/core/offline/outbox_repository.dart'
    show OutboxRepository;
import 'package:go_wind_wms/src/core/repositories/user_auth_cache.dart'
    show UserAuthCache;

/// 离线队列重放调度器。
///
/// 触发源（任一命中即尝试重放）：
/// - 连接恢复（[Connectivity.onConnectivityChanged] 变为有网）；
/// - 应用回到前台（[AppLifecycleState.resumed]，长时间后台可能已换网）；
/// - [start] 时的首轮（上次退出前可能留有未完成队列）；
/// - 入队后立即尝试一次（[nudge]，见 [OperationGateway]）。
///
/// 并发保护：[_flushing] 期间的新触发只置位 [_pendingNudge]，
/// 本轮结束再补跑一次，避免多入口重入把同一条作业派发两遍。
///
/// 退避：网络类失败按 `2^n` 秒封顶 [maxBackoff] 重试；成功或业务失败
/// 则重置。业务失败的条目由 flusher 标记 failed，不再回到 pending。
class OutboxSyncManager with WidgetsBindingObserver {
  /// 单次退避上限。
  static const Duration maxBackoff = Duration(minutes: 5);

  final OutboxFlusher _flusher;
  final OutboxRepository _outbox;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _retryTimer;
  ValueNotifier<bool>? _loginState;
  int _attempt = 0;
  bool _flushing = false;
  bool _pendingNudge = false;
  bool _started = false;

  /// 最近一次成功重放的条数（UI 提示口径）。
  int lastFlushed = 0;

  OutboxSyncManager(this._flusher, this._outbox);

  /// 开始监听。重复调用无副作用。
  void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _connectivitySub = Connectivity()
        .onConnectivityChanged
        .listen(_onConnectivityChanged);
    // 换账号后当前账号的可见队列变了：刷计数并试一轮。
    if (GetIt.instance.isRegistered<UserAuthCache>()) {
      _loginState = GetIt.instance<UserAuthCache>().loginStateNotifier;
      _loginState!.addListener(_onLoginStateChanged);
    }
    // 首轮：上次退出前可能留有队列，先把积压数显出来再试一次重放。
    unawaited(_outbox.refreshPendingCount());
    unawaited(flushNow());
  }

  void stop() {
    _started = false;
    _retryTimer?.cancel();
    _retryTimer = null;
    _connectivitySub?.cancel();
    _connectivitySub = null;
    _loginState?.removeListener(_onLoginStateChanged);
    _loginState = null;
    WidgetsBinding.instance.removeObserver(this);
  }

  void _onLoginStateChanged() {
    unawaited(_outbox.refreshPendingCount());
    if (GetIt.instance<UserAuthCache>().hasLogin) unawaited(flushNow());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(flushNow());
  }

  void _onConnectivityChanged(List<ConnectivityResult> result) {
    if (result.contains(ConnectivityResult.none)) return;
    // 网络刚恢复，退避计时不再有意义。
    _retryTimer?.cancel();
    _retryTimer = null;
    _attempt = 0;
    unawaited(flushNow());
  }

  /// 入队后提示一次：有网时立刻重放，不必等下一个触发源。
  void nudge() => unawaited(flushNow());

  /// 立即重放；并发调用会合并。
  Future<void> flushNow() async {
    if (_flushing) {
      _pendingNudge = true;
      return;
    }
    _flushing = true;
    try {
      do {
        _pendingNudge = false;
        lastFlushed = await _flusher.flush();
        if (_flusher.lastFlushHadFailure) {
          _scheduleRetry();
        } else {
          _attempt = 0;
          _retryTimer?.cancel();
          _retryTimer = null;
        }
      } while (_pendingNudge);
    } finally {
      _flushing = false;
    }
  }

  void _scheduleRetry() {
    _retryTimer?.cancel();
    _attempt += 1;
    final seconds = 1 << (_attempt > 8 ? 8 : _attempt - 1); // 1,2,4,...256
    final delay = Duration(seconds: seconds);
    _retryTimer = Timer(
      delay > maxBackoff ? maxBackoff : delay,
      () => unawaited(flushNow()),
    );
  }
}
