import 'package:go_wind_wms/src/core/utilities/convert.dart';
import 'package:go_wind_wms/generated/api/app/service/v1/index.dart'
    show InventoryServiceV1StockMove, InventoryServiceV1StockPicking;

/// 出库拣货单领域模型。
///
/// 纯 Dart 值对象；由 data 层从 `/app/v1/stock-pickings/by-number` 响应映射而来。
/// 状态机派生态由服务端聚合（derivedState）：
/// DRAFT 可确认 → CONFIRMED 可校验（FEFO 扣减）→ DONE 终态。
class PickingOrder {
  final int id;
  final String pickingNumber;
  final String derivedState;
  final String? partnerCode;
  final String? createdAt;
  final List<MoveLine> moves;

  const PickingOrder({
    required this.id,
    required this.pickingNumber,
    required this.derivedState,
    this.partnerCode,
    this.createdAt,
    required this.moves,
  });

  factory PickingOrder.fromDto(InventoryServiceV1StockPicking dto) {
    return PickingOrder(
      id: parseInt64(dto.id),
      pickingNumber: dto.pickingNumber ?? '',
      // 枚举只经 `.value`（wire 字符串）取值，`.name` 是驼峰标识符。
      derivedState: dto.derivedState?.value ?? 'DRAFT',
      partnerCode: dto.partnerCode,
      createdAt: dto.createdAt,
      moves: (dto.moves ?? const [])
          .asMap()
          .entries
          .map((e) => MoveLine.fromDto(e.value, fallbackKey: e.key))
          .toList(growable: false),
    );
  }

  bool get isDraft => derivedState == 'DRAFT';
  bool get isConfirmed => derivedState == 'CONFIRMED';
  bool get isDone => derivedState == 'DONE';
}

/// 出库明细行（move 计划）。
///
/// [key] 为行标识（dto id 缺失时回退为下标），供页面 keyed 渲染。
class MoveLine {
  final int key;
  final int? moveId;
  final String productCode;
  final int plannedQuantity;
  final String? lotName;
  final String? expiryDate;

  const MoveLine({
    required this.key,
    this.moveId,
    required this.productCode,
    required this.plannedQuantity,
    this.lotName,
    this.expiryDate,
  });

  factory MoveLine.fromDto(
    InventoryServiceV1StockMove dto, {
    required int fallbackKey,
  }) {
    return MoveLine(
      key: dto.id == null ? fallbackKey : parseInt64(dto.id),
      moveId: parseInt64OrNull(dto.id),
      productCode: dto.productCode ?? '',
      plannedQuantity: parseInt64(dto.plannedQuantity),
      lotName: dto.lotName,
      expiryDate: dto.expiryDate,
    );
  }
}

/// 校验落账的批次登记草稿（后端按 productCode+lotName 关联到 move）。
class LotAssignmentDraft {
  final String productCode;
  final String lotName;
  final String? expiryDate;

  const LotAssignmentDraft({
    required this.productCode,
    required this.lotName,
    this.expiryDate,
  });

  Map<String, dynamic> toJson() => {
        'productCode': productCode,
        'lotName': lotName,
        if (expiryDate != null) 'expiryDate': expiryDate,
      };

  factory LotAssignmentDraft.fromJson(Map<String, dynamic> json) {
    return LotAssignmentDraft(
      productCode: json['productCode'] as String? ?? '',
      lotName: json['lotName'] as String? ?? '',
      expiryDate: json['expiryDate'] as String?,
    );
  }
}

/// 新建出库单的行草稿（商品 + 计划出库数）。
class OutboundMoveDraft {
  final String productCode;
  final int plannedQuantity;

  const OutboundMoveDraft({
    required this.productCode,
    required this.plannedQuantity,
  });

  Map<String, dynamic> toJson() => {
    'productCode': productCode,
    'plannedQuantity': '$plannedQuantity',
  };
}

/// 仓库（新建出库单的来源选择）。
class OutboundWarehouse {
  final String code;
  final String name;

  const OutboundWarehouse({required this.code, required this.name});
}
