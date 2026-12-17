import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:go_wind_wms/src/core/offline/outbox_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('v1 库升级到 v2 补出 user_id 且存量保留', () async {
    const path = 'mig_test.db';
    await databaseFactory.deleteDatabase(path);
    final old = await databaseFactory.openDatabase(path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, v) => db.execute('''
          CREATE TABLE outbox (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            op_type TEXT NOT NULL, payload_json TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'pending',
            retry_count INTEGER NOT NULL DEFAULT 0, last_error TEXT,
            created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)
        '''),
      ));
    await old.insert('outbox', {
      'op_type': 'stocktake', 'payload_json': '{"diff":3}',
      'status': 'pending', 'created_at': 1, 'updated_at': 1,
    });
    await old.close();

    final db = OutboxDatabase(path);
    final rows = await (await db.database).query('outbox');
    expect(rows.single['user_id'], 0);
    expect(rows.single['payload_json'], '{"diff":3}');
    await db.close();
    await databaseFactory.deleteDatabase(path);
  });
}
