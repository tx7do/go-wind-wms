import 'package:flutter/material.dart' show MaterialPage;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_wind_wms/src/core/logic/approval_badge/approval_badge_cubit.dart'
    show ApprovalBadgeCubit, ApprovalBadgeReady, ApprovalBadgeState;

import 'package:go_router/go_router.dart';
import 'package:get_it/get_it.dart' show GetIt;

import 'package:go_wind_wms/src/core/constants/index.dart' show AppRoutePath;
import 'package:go_wind_wms/src/core/scan/scan_page.dart';
import 'package:go_wind_wms/src/core/repositories/user_auth_cache.dart'
    show UserAuthCache;
import 'package:go_wind_wms/src/core/widgets/not_found_page.dart';
import 'package:go_wind_wms/src/app/home_shell.dart';
import 'package:go_wind_wms/src/app_router/route_names.dart' show RouteNames;
import 'package:go_wind_wms/src/features/auth/domain/auth_repository.dart'
    show AuthRepository;
import 'package:go_wind_wms/src/features/auth/presentation/login_cubit.dart';
import 'package:go_wind_wms/src/features/auth/presentation/login_page.dart';
import 'package:go_wind_wms/src/features/dashboard/domain/dashboard_repository.dart'
    show DashboardRepository;
import 'package:go_wind_wms/src/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:go_wind_wms/src/features/dashboard/presentation/dashboard_page.dart';
import 'package:go_wind_wms/src/features/approval/domain/approval_models.dart'
    show ApprovalFilter;
import 'package:go_wind_wms/src/features/approval/domain/approval_repository.dart'
    show ApprovalRepository;
import 'package:go_wind_wms/src/features/approval/presentation/approval_cubit.dart';
import 'package:go_wind_wms/src/features/approval/presentation/approval_page.dart';
import 'package:go_wind_wms/src/features/profile/domain/profile_repository.dart'
    show ProfileRepository;
import 'package:go_wind_wms/src/features/profile/presentation/profile_cubit.dart';
import 'package:go_wind_wms/src/features/profile/presentation/profile_page.dart';
import 'package:go_wind_wms/src/features/asn/domain/asn_repository.dart';
import 'package:go_wind_wms/src/features/asn/presentation/asn_cubit.dart';
import 'package:go_wind_wms/src/features/asn/presentation/asn_detail_page.dart';
import 'package:go_wind_wms/src/features/asn/presentation/asn_page.dart';
import 'package:go_wind_wms/src/features/outbound/presentation/outbound_cubit.dart';
import 'package:go_wind_wms/src/features/outbound/presentation/outbound_page.dart';
import 'package:go_wind_wms/src/features/outbound/domain/outbound_repository.dart'
    show OutboundRepository;
import 'package:go_wind_wms/src/core/offline/operation_gateway.dart'
    show OperationGateway;
import 'package:go_wind_wms/src/features/wms/domain/wms_repository.dart'
    show WmsRepository;
import 'package:go_wind_wms/src/features/wms/presentation/wms_cubit.dart';
import 'package:go_wind_wms/src/features/wms/presentation/wms_page.dart';

/// 路由构造。
///
/// 必须在 [UserAuthCache] / [AuthRepository] 已于 GetIt 注册（[init] 完成）后
/// 调用：[refreshListenable] 依赖 `loginStateNotifier`，[redirect] 读取 `hasLogin`，
/// 登录路由的 [LoginCubit] 依赖 [AuthRepository]。
GoRouter createAppRouter() {
  final cache = GetIt.instance<UserAuthCache>();
  final authRepository = GetIt.instance<AuthRepository>();

  return GoRouter(
    initialLocation: AppRoutePath.home,
    refreshListenable: cache.loginStateNotifier,
    redirect: (context, state) => _guard(cache, state),
    errorBuilder: (context, state) => const NotFoundPage(),
    routes: [
      GoRoute(
        name: RouteNames.login,
        path: AppRoutePath.login,
        builder: (context, state) => BlocProvider(
          create: (_) => LoginCubit(authRepository),
          child: const LoginPage(),
        ),
      ),
      // 全屏扫码页：置于 shell 之外，覆盖底部导航；pop 返回扫到的码文本。
      GoRoute(
        name: RouteNames.scan,
        path: AppRoutePath.scan,
        pageBuilder: (context, state) => MaterialPage(
          fullscreenDialog: true,
          child: const ScanPage(),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => BlocProvider<
          ApprovalBadgeCubit>.value(
          value: GetIt.instance<ApprovalBadgeCubit>(),
          child: HomeShell(navigationShell: navigationShell),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: RouteNames.home,
                path: AppRoutePath.home,
                builder: (context, state) => BlocProvider(
                  create: (_) => DashboardCubit(
                    GetIt.instance<DashboardRepository>(),
                  )..load(),
                  child: const DashboardPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: RouteNames.approval,
                path: AppRoutePath.approval,
                builder: (context, state) => BlocProvider(
                  create: (_) => ApprovalCubit(
                    GetIt.instance<ApprovalRepository>(),
                  )..load(ApprovalFilter.all),
                  child: const ApprovalPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: RouteNames.wms,
                path: AppRoutePath.wms,
                builder: (context, state) => BlocProvider(
                  create: (_) => WmsCubit(
                    GetIt.instance<WmsRepository>(),
                  )..load(),
                  child: const WmsPage(),
                ),
                routes: [
                  GoRoute(
                    name: RouteNames.outbound,
                    path: 'outbound',
                    builder: (context, state) => BlocProvider(
                      create: (_) => OutboundCubit(
                        GetIt.instance<OutboundRepository>(),
                        GetIt.instance<OperationGateway>(),
                      ),
                      child: const OutboundPage(),
                    ),
                  ),
                  GoRoute(
                    name: RouteNames.asn,
                    path: 'asn',
                    builder: (context, state) => BlocProvider(
                      create: (_) => AsnCubit(
                        GetIt.instance<AsnRepository>(),
                        GetIt.instance<OperationGateway>(),
                      )..load(),
                      child: const AsnPage(),
                    ),
                    routes: [
                      GoRoute(
                        name: RouteNames.asnDetail,
                        path: 'detail/:id',
                        builder: (context, state) {
                          final id = int.tryParse(
                                state.pathParameters['id'] ?? '',
                              ) ??
                              0;
                          return BlocProvider(
                            create: (_) => AsnCubit(
                              GetIt.instance<AsnRepository>(),
                              GetIt.instance<OperationGateway>(),
                            ),
                            child: AsnDetailPage(asnId: id),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: RouteNames.profile,
                path: AppRoutePath.profile,
                builder: (context, state) => BlocProvider(
                  create: (_) => ProfileCubit(
                    GetIt.instance<ProfileRepository>(),
                    GetIt.instance<AuthRepository>(),
                  )..load(),
                  child: const ProfilePage(),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

/// 鉴权路由守卫。
///
/// - 未登录访问任意非登录路由 → 重定向至登录页。
/// - 已登录访问登录页 → 重定向至 home。
/// - 其余放行。
///
/// `loginStateNotifier` 变化时 GoRouter 经 `refreshListenable` 重新求值本守卫，
/// 从而在登录/登出瞬间完成跳转。
String? _guard(UserAuthCache cache, GoRouterState state) {
  final loggedIn = cache.hasLogin;
  final isLoginRoute = state.matchedLocation == AppRoutePath.login;
  if (!loggedIn) {
    return isLoginRoute ? null : AppRoutePath.login;
  }
  return isLoginRoute ? AppRoutePath.home : null;
}
