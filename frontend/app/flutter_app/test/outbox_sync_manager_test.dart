import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:go_wind_wms/src/core/offline/outbox_database.dart';
import 'package:go_wind_wms/src/core/offline/outbox_flusher.dart';
import 'package:go_wind_wms/src/core/offline/outbox_repository.dart';
import 'package:go_wind_wms/src/core/offline/outbox_sync_manager.dart';

/// 直接驱动 [OutboxFlusher] 的假实现，统计 flush 次数与返回码。
class _FakeFlusher implements OutboxFlusher {
  int calls = 0;
  int successPerCall = 0;
  bool failNetwork = false;
  Completer<void>? gate;

  @override
  bool lastFlushHadFailure = false;

  @override
  Future<int> flush() async {
    calls += 1;
    if (gate != null) await gate!.future;
    lastFlushHadFailure = failNetwork;
    return successPerCall;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late OutboxDatabase db;
  late OutboxRepository outbox;
  late _FakeFlusher flusher;
  late OutboxSyncManager manager;

  setUp(() {
    db = OutboxDatabase();
    outbox = OutboxRepository(db);
    flusher = _FakeFlusher();
    manager = OutboxSyncManager(flusher, outbox);
  });

  tearDown(() async {
    manager.stop();
    await db.close();
  });

  test('并发 flush 合并为单次派发并补跑一轮', () async {
    final gate = Completer<void>();
    flusher.gate = gate;

    final first = manager.flushNow();
    await Future<void>.delayed(Duration.zero);
    // 重放进行中再次触发：只置位 nudge，不并行派发。
    await manager.flushNow();
    await manager.flushNow();
    expect(flusher.calls, 1);

    gate.complete();
    await first;
    flusher.gate = null;
    await Future<void>.delayed(Duration.zero);
    // 结束时的补跑最多再派发一次。
    expect(flusher.calls, 2);
  });

  test('网络类失败后按退避重试', () async {
    flusher.failNetwork = true;
    await manager.flushNow();
    expect(flusher.calls, 1);
    // 首次退避 1s；等待后应再触发一轮。
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(flusher.calls, greaterThanOrEqualTo(2));
  });

  test('成功则重置退避不再重试', () async {
    flusher.successPerCall = 1;
    await manager.flushNow();
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(flusher.calls, 1);
    expect(manager.lastFlushed, 1);
  });
}
