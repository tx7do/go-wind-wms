import 'dart:async';

import 'package:dio/dio.dart' show Dio;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_wind_wms/generated/api/app/service/v1/index.dart'
    show ApiClient;

import 'package:go_wind_wms/src/core/config/environments.dart';
import 'package:go_wind_wms/src/core/repositories/init.dart' as repos;
import 'package:go_wind_wms/src/core/transport/http/index.dart'
    show DioClientTransport;
import 'package:go_wind_wms/src/core/transport/init.dart' as transport;
import 'package:go_wind_wms/src/core/transport/http/global_error_notifier.dart'
    show GlobalErrorNotifier;
import 'package:go_wind_wms/src/core/widgets/error_page.dart';
import 'package:go_wind_wms/src/features/approval/data/approval_repository_impl.dart'
    show createApprovalRepositoryImpl;
import 'package:go_wind_wms/src/features/profile/data/profile_repository_impl.dart'
    show createProfileRepositoryImpl;
import 'package:go_wind_wms/src/features/profile/domain/profile_repository.dart'
    show ProfileRepository;
import 'package:go_wind_wms/src/features/approval/domain/approval_repository.dart'
    show ApprovalRepository;
import 'package:go_wind_wms/src/core/offline/operation_gateway.dart'
    show OperationGateway;
import 'package:go_wind_wms/src/core/offline/outbox_database.dart'
    show OutboxDatabase;
import 'package:go_wind_wms/src/core/offline/outbox_flusher.dart'
    show OutboxFlusher;
import 'package:go_wind_wms/src/core/offline/outbox_sync_manager.dart'
    show OutboxSyncManager;
import 'package:go_wind_wms/src/core/offline/outbox_repository.dart'
    show OutboxRepository;
import 'package:go_wind_wms/src/features/outbound/data/outbound_repository_impl.dart'
    show createOutboundRepositoryImpl;
import 'package:go_wind_wms/src/features/outbound/domain/outbound_repository.dart'
    show OutboundRepository;
import 'package:go_wind_wms/src/features/auth/data/auth_repository_impl.dart'
    show createAuthRepositoryImpl;
import 'package:go_wind_wms/src/features/auth/domain/auth_repository.dart'
    show AuthRepository;
import 'package:go_wind_wms/src/features/dashboard/data/dashboard_repository_impl.dart'
    show createDashboardRepositoryImpl;
import 'package:go_wind_wms/src/features/dashboard/domain/dashboard_repository.dart'
    show DashboardRepository;
import 'package:go_wind_wms/src/features/dict/data/dict_repository_impl.dart'
    show createDictRepositoryImpl;
import 'package:go_wind_wms/src/features/dict/domain/dict_repository.dart'
    show DictRepository;
import 'package:go_wind_wms/src/features/asn/data/asn_repository_impl.dart';
import 'package:go_wind_wms/src/features/asn/domain/asn_repository.dart';
import 'package:go_wind_wms/src/features/wms/data/wms_repository_impl.dart'
    show createWmsRepositoryImpl;
import 'package:go_wind_wms/src/features/wms/domain/wms_repository.dart'
    show WmsRepository;
import 'package:get_it/get_it.dart' show GetIt;

import 'package:go_wind_wms/src/core/logic/approval_badge/approval_badge_cubit.dart'
    show ApprovalBadgeCubit;
import 'package:go_wind_wms/src/core/repositories/user_auth_cache.dart'
    show UserAuthCache;
import 'package:go_wind_wms/src/core/transport/sse/sse_client.dart'
    show SseClient;
import 'package:go_wind_wms/src/core/transport/sse/sse_bootstrap.dart'
    show initSse;

import 'init_thirdparty_plugins.dart';

/// 应用初始化
Future<void> init() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Environments.init();

  await initThirdPartyPlugins();

  _initTransport();

  await repos.init();

  _initErrorWidget();
}

/// 初始化传输层
void _initTransport() {
  transport.init();

  final getIt = GetIt.instance;
  getIt.registerLazySingleton<ApiClient>(
    () => ApiClient(DioClientTransport(dio: GetIt.instance<Dio>())),
  );
  getIt.registerLazySingleton<GlobalErrorNotifier>(
    () => GlobalErrorNotifier(),
  );
  getIt.registerLazySingleton<AuthRepository>(
    () => createAuthRepositoryImpl(),
  );
  getIt.registerLazySingleton<DashboardRepository>(
    () => createDashboardRepositoryImpl(),
  );
  getIt.registerLazySingleton<DictRepository>(
    () => createDictRepositoryImpl(),
  );
  getIt.registerLazySingleton<WmsRepository>(
    () => createWmsRepositoryImpl(),
  );
  getIt.registerLazySingleton<AsnRepository>(
    () => createAsnRepositoryImpl(),
  );
  getIt.registerLazySingleton<ApprovalRepository>(
    () => createApprovalRepositoryImpl(),
  );
  getIt.registerLazySingleton<ProfileRepository>(
    () => createProfileRepositoryImpl(),
  );
  // 审批待办红点 + SSE 推送（登录态驱动连接，60s 轮询兜底）。
  getIt.registerLazySingleton<ApprovalBadgeCubit>(
    () => ApprovalBadgeCubit(getIt<ApprovalRepository>()),
  );
  getIt.registerLazySingleton<SseClient>(
    () => SseClient(
      urlOf: () => Environments.sseUrl,
      tokenOf: () => getIt<UserAuthCache>().accessToken,
    ),
  );
  // 离线 outbox：网络断开时作业入队，恢复后重放。
  getIt.registerLazySingleton<OutboxRepository>(
    () => OutboxRepository(OutboxDatabase()),
  );
  getIt.registerLazySingleton<OperationGateway>(
    () => OperationGateway(getIt<OutboxRepository>()),
  );
  getIt.registerLazySingleton<OutboxFlusher>(
    () => OutboxFlusher(
      getIt<OutboxRepository>(),
      getIt<WmsRepository>(),
      getIt<AsnRepository>(),
      getIt<OutboundRepository>(),
    ),
  );
  getIt.registerLazySingleton<OutboxSyncManager>(
    () => OutboxSyncManager(
      getIt<OutboxFlusher>(),
      getIt<OutboxRepository>(),
    ),
  );
  getIt.registerLazySingleton<OutboundRepository>(
    () => createOutboundRepositoryImpl(),
  );
}

/// 自定义报错页面
void _initErrorWidget() {
  ErrorWidget.builder = (FlutterErrorDetails details) {
    debugPrint(details.toString());

    if (kDebugMode) {
      return ErrorWidget(details.exception);
    }

    return CustomErrorWidget(errorMessage: details.exceptionAsString());
  };
}

/// 清理
void globalDispose() {}
