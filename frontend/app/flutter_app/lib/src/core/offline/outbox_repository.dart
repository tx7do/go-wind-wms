import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart' show GetIt;

import 'package:go_wind_wms/src/core/offline/outbox_database.dart';
import 'package:go_wind_wms/src/core/repositories/user_auth_cache.dart'
    show UserAuthCache;

/// 离线作业类型。
enum OutboxOpType {
  internalTransfer('internalTransfer'),
  stocktake('stocktake'),
  asnReceive('asnReceive'),
  asnPutaway('asnPutaway'),
  asnAnnounce('asnAnnounce'),
  asnCancel('asnCancel'),
  asnClose('asnClose'),
  outboundConfirm('outboundConfirm'),
  outboundValidate('outboundValidate');

  final String value;

  const OutboxOpType(this.value);

  static OutboxOpType fromValue(String v) => OutboxOpType.values.firstWhere(
        (t) => t.value == v,
        orElse: () => throw ArgumentError('Unknown outbox op type: $v'),
      );
}

/// 队列条目。
class OutboxEntry {
  final int id;
  final OutboxOpType opType;
  final Map<String, dynamic> payload;
  final String status;
  final int retryCount;
  final String? lastError;
  final int createdAt;
  final int updatedAt;
  final int userId;

  const OutboxEntry({
    required this.id,
    required this.opType,
    required this.payload,
    required this.status,
    required this.retryCount,
    this.lastError,
    required this.createdAt,
    required this.updatedAt,
    this.userId = 0,
  });

  OutboxEntry.fromRow(Map<String, Object?> row)
      : id = row['id'] as int,
        opType = OutboxOpType.fromValue(row['op_type'] as String),
        payload =
            (jsonDecode(row['payload_json'] as String) as Map).cast<String, dynamic>(),
        status = row['status'] as String,
        retryCount = row['retry_count'] as int? ?? 0,
        lastError = row['last_error'] as String?,
        createdAt = row['created_at'] as int? ?? 0,
        updatedAt = row['updated_at'] as int? ?? 0,
        userId = row['user_id'] as int? ?? 0;
}

/// 离线作业队列仓储（sqflite）。
///
/// 单消费者语义：入队前置 pendingCount 通知（驱动离线横幅），
/// flush 由 [OutboxFlusher] 独占推进。
class OutboxRepository {
  final OutboxDatabase _database;

  /// 待同步条数（横幅展示）。
  final ValueNotifier<int> pendingCount = ValueNotifier<int>(0);

  /// 失败条数（横幅失败入口展示）。
  final ValueNotifier<int> failedCount = ValueNotifier<int>(0);

  OutboxRepository(this._database);

  /// 当前登录账号；未登录为 0。
  int get _currentUserId {
    if (!GetIt.instance.isRegistered<UserAuthCache>()) return 0;
    return GetIt.instance<UserAuthCache>().userId;
  }

  /// 入队一条作业；返回条目 id。
  Future<int> enqueue(OutboxOpType opType, Map<String, dynamic> payload) async {
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await db.insert(
      OutboxDatabase.tableOutbox,
      {
        'op_type': opType.value,
        'payload_json': jsonEncode(payload),
        'status': 'pending',
        'retry_count': 0,
        'created_at': now,
        'updated_at': now,
        'user_id': _currentUserId,
      },
    );
    await _syncPendingCount();
    return id;
  }

  /// 取一批待重放条目（FIFO），仅限当前账号。
  ///
  /// `user_id = 0` 是升级前的存量条目，归属不明，一并重放。
  Future<List<OutboxEntry>> peekPending({int limit = 50}) async {
    final db = await _database.database;
    final rows = await db.query(
      OutboxDatabase.tableOutbox,
      where: "status = 'pending' AND (user_id = ? OR user_id = 0)",
      whereArgs: [_currentUserId],
      orderBy: 'created_at ASC, id ASC',
      limit: limit,
    );
    return rows.map(OutboxEntry.fromRow).toList(growable: false);
  }

  /// 取失败条目（待用户处理）。
  Future<List<OutboxEntry>> listFailed({int limit = 100}) async {
    final db = await _database.database;
    final rows = await db.query(
      OutboxDatabase.tableOutbox,
      where: "status = 'failed'",
      orderBy: 'updated_at DESC',
      limit: limit,
    );
    return rows.map(OutboxEntry.fromRow).toList(growable: false);
  }

  /// 把失败条目重新置回 pending（用户选择重试）。
  Future<void> requeue(int id) async {
    final db = await _database.database;
    await db.rawUpdate(
      'UPDATE ${OutboxDatabase.tableOutbox} SET '
      "status = 'pending', retry_count = 0, updated_at = ? WHERE id = ?",
      [DateTime.now().millisecondsSinceEpoch, id],
    );
    await _syncPendingCount();
  }

  /// 丢弃条目（用户选择放弃）。
  Future<void> discard(int id) async {
    final db = await _database.database;
    await db.delete(
      OutboxDatabase.tableOutbox,
      where: 'id = ?',
      whereArgs: [id],
    );
    await _syncPendingCount();
  }

  /// 成功：移除条目并刷新计数。
  Future<void> markDone(int id) async {
    final db = await _database.database;
    await db.delete(
      OutboxDatabase.tableOutbox,
      where: 'id = ?',
      whereArgs: [id],
    );
    await _syncPendingCount();
  }

  /// 网络类失败：保持 pending、累加重试、记录错误（退避交给 flush 调度方）。
  Future<void> markRetry(int id, Object error) async {
    final db = await _database.database;
    await db.rawUpdate(
      'UPDATE ${OutboxDatabase.tableOutbox} SET '
      'retry_count = retry_count + 1, last_error = ?, updated_at = ?, '
      "status = 'pending' WHERE id = ?",
      [
        error.toString(),
        DateTime.now().millisecondsSinceEpoch,
        id,
      ],
    );
    await _syncPendingCount();
  }

  /// 业务类失败（服务端守卫拒绝，重放无意义）：标记 failed。
  Future<void> markFailed(int id, Object error) async {
    final db = await _database.database;
    await db.rawUpdate(
      'UPDATE ${OutboxDatabase.tableOutbox} SET '
      "status = 'failed', last_error = ?, updated_at = ? WHERE id = ?",
      [
        error.toString(),
        DateTime.now().millisecondsSinceEpoch,
        id,
      ],
    );
    await _syncPendingCount();
  }

  Future<void> _syncPendingCount() async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      "SELECT COUNT(*) AS c FROM ${OutboxDatabase.tableOutbox} "
      "WHERE status = 'pending'",
    );
    pendingCount.value = rows.first['c'] as int? ?? 0;
    final failed = await db.rawQuery(
      "SELECT COUNT(*) AS c FROM ${OutboxDatabase.tableOutbox} "
      "WHERE status = 'failed'",
    );
    failedCount.value = failed.first['c'] as int? ?? 0;
  }

  /// 按库内现状刷新待同步计数（启动时调用，恢复上次残留的积压数）。
  Future<void> refreshPendingCount() => _syncPendingCount();
}

/// 供 [init] 注册时构造（GetIt lazy singleton）。
OutboxRepository createOutboxRepository() {
  return OutboxRepository(GetIt.instance<OutboxDatabase>());
}
