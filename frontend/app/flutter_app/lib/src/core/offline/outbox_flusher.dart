import 'package:go_wind_wms/generated/api/app/service/v1/index.dart'
    show AsnServiceV1AsnQcStatus;
import 'package:go_wind_wms/src/core/offline/outbox_repository.dart'
    show OutboxEntry, OutboxOpType, OutboxRepository;
import 'package:go_wind_wms/src/features/asn/domain/asn_failure.dart'
    show AsnNetworkFailure;
import 'package:go_wind_wms/src/features/asn/domain/asn_models.dart'
    show PutawayLineDraft, ReceiveLineDraft;
import 'package:go_wind_wms/src/features/asn/domain/asn_repository.dart'
    show AsnRepository;
import 'package:go_wind_wms/src/features/outbound/domain/outbound_failure.dart'
    show OutboundNetworkFailure;
import 'package:go_wind_wms/src/features/outbound/domain/outbound_models.dart'
    show LotAssignmentDraft;
import 'package:go_wind_wms/src/features/outbound/domain/outbound_repository.dart'
    show OutboundRepository;
import 'package:go_wind_wms/src/features/profile/domain/profile_failure.dart'
    show ProfileNetworkFailure;
import 'package:go_wind_wms/src/features/wms/domain/wms_failure.dart'
    show WmsNetworkFailure;
import 'package:go_wind_wms/src/features/wms/domain/wms_models.dart'
    show InternalTransferDraft, StocktakeDraft;
import 'package:go_wind_wms/src/features/wms/domain/wms_repository.dart'
    show WmsRepository;

/// 离线队列重放器。
///
/// 语义：
/// - 逐条 FIFO 重放；成功即从队列删除；
/// - 网络类失败（[isNetworkError]）→ 保持 pending、retry_count+1，
///   等待下一次触发（连接恢复 / resume / 手动）；
/// - 业务类失败（服务端守卫拒绝：状态机流转、超量等）→ 标记 failed 不再重放
///   （离线期间服务端状态可能已前进，以服务端为准，由「同步结果」提示用户）。
class OutboxFlusher {
  final OutboxRepository _outbox;
  final WmsRepository _wms;
  final AsnRepository _asn;
  final OutboundRepository _outbound;

  /// 最近一次 flush 是否存在失败条目（提示口径）。
  bool lastFlushHadFailure = false;

  OutboxFlusher(this._outbox, this._wms, this._asn, this._outbound);

  /// 重放全部 pending 条目；返回成功条数。
  Future<int> flush() async {
    var success = 0;
    lastFlushHadFailure = false;
    while (true) {
      final ops = await _outbox.peekPending(limit: 50);
      if (ops.isEmpty) break;
      for (final op in ops) {
        try {
          await _dispatch(op);
          await _outbox.markDone(op.id);
          success += 1;
        } on Object catch (e) {
          if (isNetworkError(e)) {
            await _outbox.markRetry(op.id, e);
            // 本轮剩余条目按序在前，网络未恢复时直接终止本轮。
            lastFlushHadFailure = true;
            return success;
          }
          await _outbox.markFailed(op.id, e);
          lastFlushHadFailure = true;
        }
      }
      if (ops.length < 50) break;
    }
    return success;
  }

  Future<void> _dispatch(OutboxEntry op) async {
    switch (op.opType) {
      case OutboxOpType.internalTransfer:
        final p = op.payload;
        await _wms.submitInternalTransfer(
          InternalTransferDraft(
            fromWarehouseCode: p['fromWarehouseCode'] as String? ?? '',
            toWarehouseCode: p['toWarehouseCode'] as String? ?? '',
            productCode: p['productCode'] as String? ?? '',
            plannedQuantity: p['plannedQuantity'] as int? ?? 0,
          ),
        );
      case OutboxOpType.stocktake:
        final p = op.payload;
        await _wms.submitStocktake(
          StocktakeDraft(
            warehouseCode: p['warehouseCode'] as String? ?? '',
            productCode: p['productCode'] as String? ?? '',
            diff: p['diff'] as int? ?? 0,
          ),
        );
      case OutboxOpType.asnReceive:
        final p = op.payload;
        await _asn.receive(
          p['asnId'] as int? ?? 0,
          (p['lines'] as List<dynamic>? ?? const [])
              .map(_receiveLineFromJson)
              .toList(growable: false),
        );
      case OutboxOpType.asnPutaway:
        final p = op.payload;
        await _asn.putaway(
          p['asnId'] as int? ?? 0,
          (p['lines'] as List<dynamic>? ?? const [])
              .map(_putawayLineFromJson)
              .toList(growable: false),
        );
      case OutboxOpType.asnAnnounce:
        await _asn.announce(op.payload['id'] as int? ?? 0);
      case OutboxOpType.asnCancel:
        await _asn.cancel(op.payload['id'] as int? ?? 0);
      case OutboxOpType.asnClose:
        await _asn.close(op.payload['id'] as int? ?? 0);
      case OutboxOpType.outboundConfirm:
        await _outbound.confirm(op.payload['id'] as int? ?? 0);
      case OutboxOpType.outboundValidate:
        final p = op.payload;
        await _outbound.validate(
          p['id'] as int? ?? 0,
          lotAssignments: (p['lotAssignments'] as List<dynamic>? ?? const [])
              .map(
                (e) => LotAssignmentDraft.fromJson(
                  (e as Map).cast<String, dynamic>(),
                ),
              )
              .toList(growable: false),
        );
    }
  }

  ReceiveLineDraft _receiveLineFromJson(dynamic e) {
    final m = (e as Map).cast<String, dynamic>();
    return ReceiveLineDraft(
      asnLineId: m['asnLineId'] as int? ?? 0,
      quantity: m['quantity'] as int? ?? 0,
      qcStatus: AsnServiceV1AsnQcStatus.fromString(
        m['qcStatus'] as String? ?? 'QC_PASS',
      ),
      lotName: m['lotName'] as String?,
      expiry: m['expiryDate'] == null
          ? null
          : DateTime.tryParse(m['expiryDate'] as String),
    );
  }

  PutawayLineDraft _putawayLineFromJson(dynamic e) {
    final m = (e as Map).cast<String, dynamic>();
    return PutawayLineDraft(
      asnLineId: m['asnLineId'] as int? ?? 0,
      quantity: m['quantity'] as int? ?? 0,
      targetLocationId: m['targetLocationId'] as int? ?? 0,
    );
  }

  /// 网络类失败判定：各 feature 的 NetworkFailure 子类
  /// （data 层把 DioException 的网络/服务端错误统一映射为该类）。
  static bool isNetworkError(Object error) {
    return error is WmsNetworkFailure ||
        error is AsnNetworkFailure ||
        error is OutboundNetworkFailure ||
        error is ProfileNetworkFailure;
  }
}
