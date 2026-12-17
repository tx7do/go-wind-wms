import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:go_wind_wms/src/core/offline/operation_gateway.dart'
    show GatewayResult, OperationGateway;
import 'package:go_wind_wms/src/core/offline/outbox_repository.dart'
    show OutboxOpType;
import 'package:go_wind_wms/src/features/asn/domain/asn_failure.dart';
import 'package:go_wind_wms/src/features/asn/domain/asn_models.dart';
import 'package:go_wind_wms/src/features/asn/domain/asn_repository.dart';
import 'package:go_wind_wms/src/features/asn/presentation/asn_state.dart';

/// ASN 视图模型。
///
/// [load] 拉取近期单据列表；[lookupByNumber] 扫码/手输查单（成功发详情态，
/// 由页面负责导航到详情页）；[receive] / [putaway] 提交作业并刷新详情。
/// 失败不抛异常，统一转为 [AsnFailureState]（message 为 i18n 键）。
///
/// 收货/上架经 [OperationGateway]：网络类失败自动入离线队列（发
/// [AsnFailureState] 的 `offlineQueued` 键提示），恢复后由重放器补传。
class AsnCubit extends Cubit<AsnState> {
  final AsnRepository _repository;
  final OperationGateway _gateway;

  AsnCubit(this._repository, this._gateway) : super(const AsnLoading());

  Future<void> load() async {
    emit(const AsnLoading());
    try {
      final items = await _repository.listAsns();
      if (!isClosed) emit(AsnListReady(items));
    } on AsnFailure catch (e) {
      if (!isClosed) emit(AsnFailureState(_messageOf(e)));
    }
  }

  /// 按单号查询；成功发 [AsnDetailReady]，返回 true 供页面导航。
  Future<bool> lookupByNumber(String number) async {
    if (number.isEmpty) return false;
    try {
      final asn = await _repository.getByNumber(number);
      if (!isClosed) emit(AsnDetailReady(asn));
      return true;
    } on AsnFailure catch (e) {
      if (!isClosed) emit(AsnFailureState(_messageOf(e)));
      return false;
    }
  }

  /// 按 id 直接拉详情（详情页进入/刷新用）。
  Future<void> refreshDetail(int asnId) async {
    emit(const AsnLoading());
    try {
      final asn = await _repository.getById(asnId);
      if (!isClosed) emit(AsnDetailReady(asn));
    } on AsnFailure catch (e) {
      if (!isClosed) emit(AsnFailureState(_messageOf(e)));
    }
  }

  /// 收货（按明细增量）。成功后以服务端最新数据刷新详情。
  Future<bool> receive(int asnId, List<ReceiveLineDraft> lines) async {
    try {
      final result = await _gateway.run(
        opType: OutboxOpType.asnReceive,
        payload: {
          'asnId': asnId,
          'lines': [
            for (final l in lines)
              {
                'asnLineId': l.asnLineId,
                'quantity': l.quantity,
                'qcStatus': l.qcStatus.value,
                'lotName': l.lotName,
                'expiryDate': l.expiry?.toIso8601String(),
              },
          ],
        },
        action: () => _repository.receive(asnId, lines),
      );
      if (result == GatewayResult.queued) {
        if (!isClosed) emit(const AsnFailureState('offlineQueued'));
        return true;
      }
      final asn = await _reloadDetail(asnId);
      if (!isClosed) emit(AsnDetailReady(asn));
      return true;
    } on AsnFailure catch (e) {
      if (!isClosed) emit(AsnFailureState(_messageOf(e)));
      return false;
    }
  }

  /// 上架（质检通过数量 → 目标库位）。成功后刷新详情。
  Future<bool> putaway(int asnId, List<PutawayLineDraft> lines) async {
    try {
      final result = await _gateway.run(
        opType: OutboxOpType.asnPutaway,
        payload: {
          'asnId': asnId,
          'lines': [
            for (final l in lines)
              {
                'asnLineId': l.asnLineId,
                'quantity': l.quantity,
                'targetLocationId': l.targetLocationId,
              },
          ],
        },
        action: () => _repository.putaway(asnId, lines),
      );
      if (result == GatewayResult.queued) {
        if (!isClosed) emit(const AsnFailureState('offlineQueued'));
        return true;
      }
      final asn = await _reloadDetail(asnId);
      if (!isClosed) emit(AsnDetailReady(asn));
      return true;
    } on AsnFailure catch (e) {
      if (!isClosed) emit(AsnFailureState(_messageOf(e)));
      return false;
    }
  }

  /// 拉取库位列表（上架目标选择，仅 INTERNAL 由调用方过滤）。
  Future<List<LocationInfo>> listLocations() {
    return _repository.listLocations();
  }

  /// 宣告到货（DRAFT → ANNOUNCED）。成功后刷新详情。
  Future<bool> announce(int asnId) => _transition(
        OutboxOpType.asnAnnounce,
        asnId,
        () => _repository.announce(asnId),
      );

  /// 取消到货通知单。成功后刷新详情。
  Future<bool> cancel(int asnId) => _transition(
        OutboxOpType.asnCancel,
        asnId,
        () => _repository.cancel(asnId),
      );

  /// 完结到货通知单（终态，允许短收）。成功后刷新详情。
  Future<bool> closeAsn(int asnId) => _transition(
        OutboxOpType.asnClose,
        asnId,
        () => _repository.close(asnId),
      );

  /// 状态迁移类动作的公共流程：走网关（可离线入队）→ 刷新详情。
  Future<bool> _transition(
    OutboxOpType opType,
    int asnId,
    Future<void> Function() action,
  ) async {
    try {
      final result = await _gateway.run(
        opType: opType,
        payload: {'id': asnId},
        action: action,
      );
      if (result == GatewayResult.queued) {
        if (!isClosed) emit(const AsnFailureState('offlineQueued'));
        return true;
      }
      final asn = await _reloadDetail(asnId);
      if (!isClosed) emit(AsnDetailReady(asn));
      return true;
    } on AsnFailure catch (e) {
      if (!isClosed) emit(AsnFailureState(_messageOf(e)));
      return false;
    }
  }

  Future<AsnInfo> _reloadDetail(int asnId) {
    return _repository.getById(asnId);
  }

  String _messageOf(AsnFailure e) {
    if (e is AsnNotFoundFailure) return 'asnNotFound';
    if (e is AsnInvalidInputFailure) return 'asnInvalidInput';
    if (e is AsnUnauthorizedFailure) return 'asnUnauthorized';
    if (e is AsnNetworkFailure) return 'asnNetwork';
    return 'asnUnknown';
  }
}
