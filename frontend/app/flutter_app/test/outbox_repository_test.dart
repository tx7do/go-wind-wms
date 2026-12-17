import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:go_wind_wms/src/core/offline/outbox_database.dart';
import 'package:go_wind_wms/src/core/offline/outbox_repository.dart';
import 'package:go_wind_wms/src/core/repositories/user_auth_cache.dart';

class _FakeAuth extends UserAuthCache {
  int uid = 0;
  @override
  int get userId => uid;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late OutboxDatabase db;
  late OutboxRepository outbox;
  late _FakeAuth auth;

  setUp(() {
    auth = _FakeAuth();
    GetIt.instance.registerSingleton<UserAuthCache>(auth);
    db = OutboxDatabase(inMemoryDatabasePath);
    outbox = OutboxRepository(db);
  });

  tearDown(() async {
    await db.close();
    await GetIt.instance.reset();
  });

  test('入队记录当前账号', () async {
    auth.uid = 7;
    final id = await outbox.enqueue(OutboxOpType.stocktake, {'diff': 1});
    final rows = await (await db.database).query(OutboxDatabase.tableOutbox);
    expect(rows.single['id'], id);
    expect(rows.single['user_id'], 7);
  });

  test('peekPending 只返回当前账号的条目', () async {
    auth.uid = 7;
    await outbox.enqueue(OutboxOpType.stocktake, {'diff': 1});
    auth.uid = 9;
    await outbox.enqueue(OutboxOpType.stocktake, {'diff': 2});

    final forNine = await outbox.peekPending();
    expect(forNine.length, 1);
    expect(forNine.single.payload['diff'], 2);

    auth.uid = 7;
    final forSeven = await outbox.peekPending();
    expect(forSeven.length, 1);
    expect(forSeven.single.payload['diff'], 1);
  });

  test('user_id 为 0 的存量条目对任何账号可见', () async {
    auth.uid = 0;
    await outbox.enqueue(OutboxOpType.stocktake, {'diff': 1});
    auth.uid = 5;
    final visible = await outbox.peekPending();
    expect(visible.length, 1);
  });

  test('failedCount 随失败与重新排队变化', () async {
    auth.uid = 1;
    final id = await outbox.enqueue(OutboxOpType.stocktake, {'diff': 1});
    expect(outbox.failedCount.value, 0);

    await outbox.markFailed(id, StateError('rejected'));
    expect(outbox.failedCount.value, 1);
    expect((await outbox.listFailed()).single.id, id);

    await outbox.requeue(id);
    expect(outbox.failedCount.value, 0);
    expect((await outbox.peekPending()).single.id, id);

    await outbox.markFailed(id, StateError('rejected again'));
    await outbox.discard(id);
    expect(outbox.failedCount.value, 0);
    expect(await outbox.listFailed(), isEmpty);
  });
}
