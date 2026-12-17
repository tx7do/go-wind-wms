import 'dart:convert' show jsonEncode;

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart' show GetIt;

import 'package:go_wind_wms/generated/l10n.dart';
import 'package:go_wind_wms/src/core/offline/outbox_repository.dart'
    show OutboxEntry, OutboxOpType, OutboxRepository;
import 'package:go_wind_wms/src/core/offline/outbox_sync_manager.dart'
    show OutboxSyncManager;

/// 同步失败作业列表。
///
/// 服务端守卫拒绝的条目（状态机已流转、超量等）不会自动重试——离线期间
/// 服务端可能已前进，盲目重放只会再被拒。这里交由用户判断：重新排队或丢弃。
class OfflineFailedPage extends StatefulWidget {
  const OfflineFailedPage({super.key});

  @override
  State<OfflineFailedPage> createState() => _OfflineFailedPageState();
}

class _OfflineFailedPageState extends State<OfflineFailedPage> {
  List<OutboxEntry>? _items;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await GetIt.instance<OutboxRepository>().listFailed();
    if (mounted) setState(() => _items = items);
  }

  Future<void> _requeue(OutboxEntry e) async {
    if (_busy) return;
    setState(() => _busy = true);
    final repo = GetIt.instance<OutboxRepository>();
    await repo.requeue(e.id);
    GetIt.instance<OutboxSyncManager>().nudge();
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _discard(OutboxEntry e) async {
    final loc = S.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(loc.offlineDiscardConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(loc.offlineFailedDiscard),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await GetIt.instance<OutboxRepository>().discard(e.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final loc = S.of(context);
    final items = _items;
    return Scaffold(
      appBar: AppBar(title: Text(loc.offlineFailedTitle)),
      body: items == null
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
              ? Center(child: Text(loc.offlineFailedEmpty))
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        loc.offlineFailedHint,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) =>
                            _buildTile(context, loc, items[i]),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildTile(BuildContext context, S loc, OutboxEntry e) {
    final ts = DateTime.fromMillisecondsSinceEpoch(e.updatedAt);
    return ListTile(
      title: Text(_opLabel(loc, e.opType)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_summary(e),
              maxLines: 2, overflow: TextOverflow.ellipsis),
          if (e.lastError != null)
            Text(
              e.lastError!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11),
            ),
          Text(
            _fmt(ts),
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ),
      isThreeLine: true,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: loc.offlineFailedRetry,
            onPressed: _busy ? null : () => _requeue(e),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: loc.offlineFailedDiscard,
            onPressed: _busy ? null : () => _discard(e),
          ),
        ],
      ),
    );
  }

  String _opLabel(S loc, OutboxOpType t) {
    return switch (t) {
      OutboxOpType.internalTransfer => loc.offlineOpInternalTransfer,
      OutboxOpType.stocktake => loc.offlineOpStocktake,
      OutboxOpType.asnReceive => loc.offlineOpAsnReceive,
      OutboxOpType.asnPutaway => loc.offlineOpAsnPutaway,
      OutboxOpType.asnAnnounce => loc.offlineOpAsnAnnounce,
      OutboxOpType.asnCancel => loc.offlineOpAsnCancel,
      OutboxOpType.asnClose => loc.offlineOpAsnClose,
      OutboxOpType.outboundConfirm => loc.offlineOpOutboundConfirm,
      OutboxOpType.outboundValidate => loc.offlineOpOutboundValidate,
    };
  }

  /// 摘要：只挑业务上有意义的字段，避免整坨 JSON。
  String _summary(OutboxEntry e) {
    final p = e.payload;
    final parts = <String>[];
    for (final key in const [
      'asnId',
      'id',
      'fromWarehouseCode',
      'toWarehouseCode',
      'warehouseCode',
      'productCode',
      'plannedQuantity',
      'diff',
    ]) {
      final v = p[key];
      if (v != null) parts.add('$key=$v');
    }
    final lines = p['lines'];
    if (lines is List) parts.add('lines=${lines.length}');
    if (parts.isEmpty) return jsonEncode(p);
    return parts.join(' · ');
  }

  String _fmt(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} '
        '${two(t.hour)}:${two(t.minute)}';
  }
}
