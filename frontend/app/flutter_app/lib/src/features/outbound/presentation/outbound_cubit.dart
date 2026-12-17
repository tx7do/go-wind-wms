import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:go_wind_wms/src/core/offline/operation_gateway.dart'
    show GatewayResult, OperationGateway;
import 'package:go_wind_wms/src/core/offline/outbox_repository.dart'
    show OutboxOpType;
import 'package:go_wind_wms/src/features/outbound/domain/outbound_failure.dart';
import 'package:go_wind_wms/src/features/outbound/domain/outbound_models.dart';
import 'package:go_wind_wms/src/features/outbound/domain/outbound_repository.dart';
import 'package:go_wind_wms/src/features/outbound/presentation/outbound_state.dart';

/// 出库扫码视图模型。
///
/// PDA 作业流：[lookup] 扫/输单号查单 → [scanSku] 逐行扫码核对
/// （同 SKU 多行一次核对，并选中为活动行）→ [scanLot] 为活动行登记批次
/// → [confirm]（DRAFT）/ [validate]（CONFIRMED，携带批次登记）。
/// 提交经 [OperationGateway]：离线自动入队（offlineQueued 提示）。
/// 失败统一转 [OutboundFailureState] 或 Ready.message（i18n 键），不抛异常。
class OutboundCubit extends Cubit<OutboundState> {
  final OutboundRepository _repository;
  final OperationGateway _gateway;

  OutboundCubit(this._repository, this._gateway)
      : super(const OutboundLoading());

  /// 按单号查单；重置核对进度。
  Future<void> lookup(String number) async {
    final trimmed = number.trim();
    if (trimmed.isEmpty) return;
    emit(const OutboundLoading());
    try {
      final order = await _repository.getByNumber(trimmed);
      if (!isClosed) emit(OutboundReady(order: order));
    } on OutboundFailure catch (e) {
      if (!isClosed) emit(OutboundFailureState(_messageOf(e)));
    }
  }

  /// 新建出库单并直接进入该单的扫码核对页。
  Future<bool> createOutgoing({
    required String warehouseCode,
    required String partnerCode,
    required List<OutboundMoveDraft> moves,
    String? remark,
  }) async {
    if (warehouseCode.isEmpty || partnerCode.isEmpty || moves.isEmpty) {
      emit(const OutboundFailureState('outboundInvalidInput'));
      return false;
    }
    emit(const OutboundLoading());
    try {
      final order = await _repository.createOutgoing(
        warehouseCode: warehouseCode,
        partnerCode: partnerCode,
        moves: moves,
        remark: remark,
      );
      if (!isClosed) {
        emit(OutboundReady(order: order, message: 'outboundCreated'));
      }
      return true;
    } on OutboundFailure catch (e) {
      if (!isClosed) emit(OutboundFailureState(_messageOf(e)));
      return false;
    }
  }

  /// 拉取仓库列表（新建出库单的来源选择）。
  Future<List<OutboundWarehouse>> listWarehouses() async {
    try {
      return await _repository.listWarehouses();
    } on OutboundFailure catch (e) {
      if (!isClosed) emit(OutboundFailureState(_messageOf(e)));
      return const [];
    }
  }

  /// 拉取近期出库单列表（仅展示，选中后走 [lookup]）。
  Future<List<PickingOrder>> listOutbound() async {
    try {
      return await _repository.listOutbound();
    } on OutboundFailure catch (e) {
      if (!isClosed) emit(OutboundFailureState(_messageOf(e)));
      return const [];
    }
  }

  /// 扫码核对：命中单内 SKU → 全部对应行标记已核对并选中；
  /// 未命中 → 一次性提示 [outboundSkuNotInOrder]。返回是否命中。
  bool scanSku(String code) {
    final s = state;
    if (s is! OutboundReady) return false;
    final sku = code.trim();
    final hit = s.order.moves.any((m) => m.productCode == sku);
    if (!hit) {
      emit(s.copyWith(message: 'outboundSkuNotInOrder'));
      return false;
    }
    emit(
      s.copyWith(
        verifiedSkus: {...s.verifiedSkus, sku},
        activeSku: sku,
        message: null,
      ),
    );
    return true;
  }

  /// 手动选中某行 SKU（点击行）。
  void selectLine(String productCode) {
    final s = state;
    if (s is! OutboundReady) return;
    emit(s.copyWith(activeSku: productCode, message: null));
  }

  /// 为活动行登记批次（扫码/手输）。返回是否登记成功。
  bool scanLot(String lotName, {String? expiryDate}) {
    final s = state;
    if (s is! OutboundReady) return false;
    final lot = lotName.trim();
    if (lot.isEmpty) return false;
    final sku = s.activeSku;
    if (sku == null || !s.verifiedSkus.contains(sku)) {
      emit(s.copyWith(message: 'outboundSelectLineFirst'));
      return false;
    }
    if (s.hasLotFor(sku, lot)) {
      emit(s.copyWith(message: 'outboundLotDuplicated'));
      return false;
    }
    emit(
      s.copyWith(
        lotAssignments: [
          ...s.lotAssignments,
          LotAssignmentDraft(
            productCode: sku,
            lotName: lot,
            expiryDate: expiryDate,
          ),
        ],
        message: 'outboundLotAdded',
      ),
    );
    return true;
  }

  /// 移除某条批次登记（点错重扫）。
  void removeLot(LotAssignmentDraft draft) {
    final s = state;
    if (s is! OutboundReady) return;
    emit(
      s.copyWith(
        lotAssignments: s.lotAssignments
            .where((a) => !(a.productCode == draft.productCode &&
                a.lotName == draft.lotName))
            .toList(growable: false),
        message: null,
      ),
    );
  }

  /// 确认拣货单（DRAFT）；成功后按服务端最新态刷新。
  Future<bool> confirm() async {
    final s = state;
    if (s is! OutboundReady || !s.order.isDraft || s.busy) return false;
    emit(s.copyWith(busy: true, message: null));
    try {
      final result = await _gateway.run(
        opType: OutboxOpType.outboundConfirm,
        payload: {'id': s.order.id},
        action: () => _repository.confirm(s.order.id),
      );
      if (result == GatewayResult.queued) {
        if (!isClosed) {
          emit(
            (state as OutboundReady).copyWith(
              busy: false,
              message: 'offlineQueued',
            ),
          );
        }
        return true;
      }
      final order = await _repository.getByNumber(s.order.pickingNumber);
      if (!isClosed) {
        emit(OutboundReady(order: order, message: 'outboundConfirmed'));
      }
      return true;
    } on OutboundFailure catch (e) {
      if (!isClosed) {
        emit(
          (state as OutboundReady).copyWith(
            busy: false,
            message: _messageOf(e),
          ),
        );
      }
      return false;
    }
  }

  /// 校验落账（CONFIRMED，FEFO 扣减），携带已登记批次。
  /// [allowUnverified] 为 true 时跳过逐行核对完整性守卫（页面弹确认后放行）。
  Future<bool> validate({bool allowUnverified = false}) async {
    final s = state;
    if (s is! OutboundReady || !s.order.isConfirmed || s.busy) return false;
    if (!allowUnverified && !s.allVerified) {
      emit(s.copyWith(message: 'outboundUnverifiedLines'));
      return false;
    }
    emit(s.copyWith(busy: true, message: null));
    try {
      final result = await _gateway.run(
        opType: OutboxOpType.outboundValidate,
        payload: {
          'id': s.order.id,
          'lotAssignments': [
            for (final a in s.lotAssignments) a.toJson(),
          ],
        },
        action: () => _repository.validate(
          s.order.id,
          lotAssignments: s.lotAssignments,
        ),
      );
      if (result == GatewayResult.queued) {
        if (!isClosed) {
          emit(
            (state as OutboundReady).copyWith(
              busy: false,
              message: 'offlineQueued',
            ),
          );
        }
        return true;
      }
      final order = await _repository.getByNumber(s.order.pickingNumber);
      if (!isClosed) {
        emit(OutboundReady(order: order, message: 'outboundValidated'));
      }
      return true;
    } on OutboundFailure catch (e) {
      if (!isClosed) {
        emit(
          (state as OutboundReady).copyWith(
            busy: false,
            message: _messageOf(e),
          ),
        );
      }
      return false;
    }
  }

  void clearMessage() {
    final s = state;
    if (s is! OutboundReady) return;
    emit(s.copyWith(message: null));
  }

  String _messageOf(OutboundFailure e) {
    if (e is OutboundNotFoundFailure) return 'outboundNotFound';
    if (e is OutboundInvalidInputFailure) return 'outboundRejected';
    if (e is OutboundUnauthorizedFailure) return 'outboundUnauthorized';
    if (e is OutboundNetworkFailure) return 'outboundNetwork';
    return 'outboundUnknown';
  }
}
