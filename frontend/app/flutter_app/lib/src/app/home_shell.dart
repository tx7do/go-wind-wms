import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:go_wind_wms/src/core/logic/approval_badge/approval_badge_cubit.dart'
    show ApprovalBadgeCubit, ApprovalBadgeReady, ApprovalBadgeState;


import 'package:go_wind_wms/generated/l10n.dart';

/// 已登录状态的外壳：底部 [NavigationBar] 在四个模块间切换。
///
/// 看板/审批/仓储/销售；销售分支含详情子路由（退货入口在详情页）。
class HomeShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const HomeShell({super.key, required this.navigationShell});

  /// 审批待办数红点（0 时不显）。
  Widget _badgeIcon(Widget icon) {
    return BlocBuilder<ApprovalBadgeCubit, ApprovalBadgeState>(
      builder: (context, state) {
        final count = state is ApprovalBadgeReady ? state.count : 0;
        if (count <= 0) return icon;
        return Badge.count(count: count, child: icon);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = S.of(context);

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard),
            label: loc.navDashboard,
          ),
          NavigationDestination(
            icon: _badgeIcon(const Icon(Icons.approval_outlined)),
            selectedIcon: _badgeIcon(const Icon(Icons.approval)),
            label: loc.navApproval,
          ),
          NavigationDestination(
            icon: const Icon(Icons.warehouse_outlined),
            selectedIcon: const Icon(Icons.warehouse),
            label: loc.navWms,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: loc.navProfile,
          ),
        ],
      ),
    );
  }
}
