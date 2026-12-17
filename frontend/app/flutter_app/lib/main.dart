import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:get_it/get_it.dart' show GetIt;

import 'package:go_wind_wms/src/app.dart' show ERPApp;
import 'package:go_wind_wms/src/init.dart' show init;
import 'package:go_wind_wms/src/core/session/session_manager.dart'
    show SessionManager;
import 'package:go_wind_wms/src/core/offline/outbox_sync_manager.dart'
    show OutboxSyncManager;
import 'package:go_wind_wms/src/core/transport/sse/sse_bootstrap.dart' show initSse;
import 'package:go_wind_wms/src/core/themes/index.dart' show AppThemeCubit;

/// 程序入口
Future<void> main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  await init();

  // 启动会话刷新管理器：监听登录状态，在访问令牌过期前主动刷新。
  // 必须在 init() 完成（UserAuthCache 已注册）后启动。
  SessionManager().start();

  // 启动离线队列重放调度：连接恢复 / 回前台 / 启动时自动补传。
  GetIt.instance<OutboxSyncManager>().start();

  // 接入 SSE 审批/通知推送（登录态驱动连接，断线自动重连）。
  initSse();

  // 初始化完成后移除原生闪屏
  FlutterNativeSplash.remove();

  run();
}

void run() {
  // ignore: missing_provider_scope
  runApp(
    MultiBlocProvider(
      providers: [BlocProvider(create: (_) => AppThemeCubit())],
      child: const ERPApp(),
    ),
  );
}
