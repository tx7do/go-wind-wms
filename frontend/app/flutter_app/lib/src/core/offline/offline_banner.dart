import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart' show GetIt;

import 'package:go_wind_wms/generated/l10n.dart';
import 'package:go_wind_wms/src/core/offline/offline_failed_page.dart'
    show OfflineFailedPage;
import 'package:go_wind_wms/src/core/offline/outbox_repository.dart'
    show OutboxRepository;
import 'package:go_wind_wms/src/core/offline/outbox_sync_manager.dart'
    show OutboxSyncManager;

/// 离线积压横幅：有 pending 或 failed 作业时贴在顶部。
///
/// 有 pending 时点击横幅手动重试；有 failed 时右侧给「查看失败」入口。
/// 两者皆无时自身收缩为空白，不影响布局。
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final outbox = GetIt.instance<OutboxRepository>();
    return ValueListenableBuilder<int>(
      valueListenable: outbox.failedCount,
      builder: (context, failed, _) {
        return ValueListenableBuilder<int>(
          valueListenable: outbox.pendingCount,
          builder: (context, count, _) {
            if (count <= 0 && failed <= 0) return const SizedBox.shrink();
            final loc = S.of(context);
            return Material(
              color: Theme.of(context).colorScheme.tertiaryContainer,
              child: SafeArea(
                bottom: false,
                child: InkWell(
                  onTap: count > 0
                      ? () => GetIt.instance<OutboxSyncManager>().flushNow()
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.cloud_upload_outlined,
                          size: 18,
                          color:
                              Theme.of(context).colorScheme.onTertiaryContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            count > 0
                                ? loc.offlinePending(count)
                                : loc.offlineFailedTitle,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onTertiaryContainer,
                                    ),
                          ),
                        ),
                        if (failed > 0)
                          TextButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const OfflineFailedPage(),
                              ),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: Theme.of(context)
                                  .colorScheme
                                  .onTertiaryContainer,
                              visualDensity: VisualDensity.compact,
                            ),
                            child: Text(
                              '${loc.offlineViewFailed} ($failed)',
                            ),
                          ),
                        if (count > 0)
                          Text(
                            loc.offlineRetryNow,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onTertiaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
