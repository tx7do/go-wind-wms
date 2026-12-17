import 'package:go_wind_wms/src/features/outbound/domain/outbound_models.dart';

/// 出库扫码视图状态。
sealed class OutboundState {
  const OutboundState();
}

/// 初始/查询中。
final class OutboundLoading extends OutboundState {
  const OutboundLoading();
}

/// 查单就绪：单据 + 逐行核对进度 + 批次登记。
///
/// - [verifiedSkus]：已扫码核对的 SKU 集合（同 SKU 多行一次核对）。
/// - [activeSku]：当前选中行（扫 SKU 自动选中，批次登记挂在其下）。
/// - [lotAssignments]：待随 Validate 提交的批次登记。
/// - [busy]：确认/校验请求进行中。
/// - [message]：一次性 i18n 提示键（由页面消费后调 [clearMessage]）。
final class OutboundReady extends OutboundState {
  final PickingOrder order;
  final Set<String> verifiedSkus;
  final String? activeSku;
  final List<LotAssignmentDraft> lotAssignments;
  final bool busy;
  final String? message;

  const OutboundReady({
    required this.order,
    this.verifiedSkus = const {},
    this.activeSku,
    this.lotAssignments = const [],
    this.busy = false,
    this.message,
  });

  bool get allVerified =>
      order.moves.every((m) => verifiedSkus.contains(m.productCode));

  int get unverifiedCount =>
      order.moves.where((m) => !verifiedSkus.contains(m.productCode)).length;

  bool hasLotFor(String productCode, String lotName) => lotAssignments.any(
        (a) => a.productCode == productCode && a.lotName == lotName,
      );

  OutboundReady copyWith({
    PickingOrder? order,
    Set<String>? verifiedSkus,
    String? activeSku,
    bool clearActiveSku = false,
    List<LotAssignmentDraft>? lotAssignments,
    bool? busy,
    String? message,
  }) {
    return OutboundReady(
      order: order ?? this.order,
      verifiedSkus: verifiedSkus ?? this.verifiedSkus,
      activeSku: clearActiveSku ? null : (activeSku ?? this.activeSku),
      lotAssignments: lotAssignments ?? this.lotAssignments,
      busy: busy ?? this.busy,
      message: message,
    );
  }
}

/// 操作失败（未找到/状态机/网络等），message 为 i18n 键。
final class OutboundFailureState extends OutboundState {
  final String message;

  const OutboundFailureState(this.message);
}
