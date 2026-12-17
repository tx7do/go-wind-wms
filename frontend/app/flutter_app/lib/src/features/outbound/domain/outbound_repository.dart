import 'package:go_wind_wms/src/features/outbound/domain/outbound_models.dart';

/// 出库（拣货单）仓储抽象。
///
/// presentation 层仅依赖本接口；实现见 data 层 [OutboundRepositoryImpl]。
abstract class OutboundRepository {
  /// 按拣货单号查单（含 moves）；未命中抛 [OutboundNotFoundFailure]。
  Future<PickingOrder> getByNumber(String number);

  /// 确认拣货单（DRAFT moves → CONFIRMED）。
  Future<void> confirm(int id);

  /// 校验拣货单（事务内 FEFO 扣减落账；CONFIRMED moves → DONE）。
  /// [lotAssignments] 为扫码登记的批次（可空）。
  Future<void> validate(int id, {List<LotAssignmentDraft>? lotAssignments});

  /// 拉取近期出库单（OUTGOING）。
  Future<List<PickingOrder>> listOutbound({int limit = 20});

  /// 仓库列表（新建出库单的来源选择）。
  Future<List<OutboundWarehouse>> listWarehouses();

  /// 新建出库单（source = 仓库接收位置，dest = 客户虚拟位置）。
  ///
  /// 后端 Create 返回 Empty 不回 id，故创建后按单号回查返回完整单据。
  Future<PickingOrder> createOutgoing({
    required String warehouseCode,
    required String partnerCode,
    required List<OutboundMoveDraft> moves,
    String? remark,
  });
}
