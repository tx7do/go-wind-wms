import 'package:sqflite/sqflite.dart';

/// 离线作业队列表结构 + 数据库打开。
///
/// 单表 outbox：`pending`（待重放）→ `done`（成功删除）/ `failed`
/// （业务性被拒，不再重试）。网络类失败保持 pending 并累加重试计数。
///
/// `user_id` 记录入队时的登录账号：重放只取当前账号的条目，
/// 避免换账号后把上一账号的作业传到别人名下。
class OutboxDatabase {
  static const String _dbName = 'go_wind_wms_outbox.db';
  static const int _dbVersion = 2;
  static const String tableOutbox = 'outbox';

  Database? _db;

  /// 测试可传独立库路径隔离数据；默认用固定库名。
  final String _path;

  OutboxDatabase([this._path = _dbName]);

  Future<Database> get database async {
    return _db ??= await _open();
  }

  Future<Database> _open() async {
    return openDatabase(
      _path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $tableOutbox (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            op_type TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'pending',
            retry_count INTEGER NOT NULL DEFAULT 0,
            last_error TEXT,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            user_id INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_outbox_status ON $tableOutbox (status, created_at)',
        );
      },
      onUpgrade: (db, from, to) async {
        // v1 → v2：补 user_id。存量条目归属不明，置 0（不限制账号）。
        if (from < 2) {
          await db.execute(
            'ALTER TABLE $tableOutbox '
            'ADD COLUMN user_id INTEGER NOT NULL DEFAULT 0',
          );
        }
      },
    );
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
