import 'package:dio/dio.dart' show DioException;
import 'package:get_it/get_it.dart' show GetIt;

import 'package:go_wind_wms/generated/api/app/service/v1/index.dart'
    show
        ApiClient,
        InventoryServiceV1ConfirmStockPickingRequest,
        InventoryServiceV1CreateStockPickingRequest,
        InventoryServiceV1StockMove,
        InventoryServiceV1StockPicking,
        InventoryServiceV1StockPicking$PickingType,
        InventoryServiceV1GetStockPickingByNumberRequest,
        InventoryServiceV1LotAssignment,
        InventoryServiceV1ValidateStockPickingRequest,
        PaginationPagingRequest;
import 'package:go_wind_wms/src/core/transport/http/api_exception.dart'
    show ApiException, ApiExceptionCategory;
import 'package:go_wind_wms/src/features/outbound/domain/outbound_failure.dart';
import 'package:go_wind_wms/src/features/outbound/domain/outbound_models.dart';
import 'package:go_wind_wms/src/features/outbound/domain/outbound_repository.dart';

/// [OutboundRepository] 的 data 层实现。
///
/// 职责：调用生成的 `StockPickingServiceClient`，将响应映射为领域模型；
/// 将传输层 [DioException]（已由统一拦截器封装为 [ApiException]）映射为
/// [OutboundFailure] 子类抛出。
class OutboundRepositoryImpl implements OutboundRepository {
  final ApiClient _api;

  OutboundRepositoryImpl(this._api);

  @override
  Future<PickingOrder> getByNumber(String number) async {
    try {
      final dto = await _api.stockPickingService.getStockPickingByNumber(
        InventoryServiceV1GetStockPickingByNumberRequest(number: number),
      );
      return PickingOrder.fromDto(dto);
    } on DioException catch (e) {
      throw _toFailure(e);
    }
  }

  @override
  Future<void> confirm(int id) async {
    try {
      await _api.stockPickingService.confirm(
        InventoryServiceV1ConfirmStockPickingRequest(id: '$id'),
      );
    } on DioException catch (e) {
      throw _toFailure(e);
    }
  }

  @override
  Future<void> validate(
    int id, {
    List<LotAssignmentDraft>? lotAssignments,
  }) async {
    try {
      await _api.stockPickingService.validate(
        InventoryServiceV1ValidateStockPickingRequest(
          id: '$id',
          lotAssignments: (lotAssignments == null || lotAssignments.isEmpty)
              ? null
              : lotAssignments
                  .map(
                    (a) => InventoryServiceV1LotAssignment(
                      productCode: a.productCode,
                      lotName: a.lotName,
                      expiryDate: a.expiryDate,
                    ),
                  )
                  .toList(),
        ),
      );
    } on DioException catch (e) {
      throw _toFailure(e);
    }
  }

  @override
  Future<List<PickingOrder>> listOutbound({int limit = 20}) async {
    try {
      final resp = await _api.stockPickingService.list(
        PaginationPagingRequest(pageSize: limit),
      );
      return (resp.items ?? const [])
          .where((p) => p.pickingType?.value == 'OUTGOING')
          .map(PickingOrder.fromDto)
          .toList(growable: false);
    } on DioException catch (e) {
      throw _toFailure(e);
    }
  }

  @override
  Future<List<OutboundWarehouse>> listWarehouses() async {
    try {
      final resp = await _api.warehouseService.list(
        PaginationPagingRequest(noPaging: true),
      );
      return [
        for (final w in resp.items ?? const [])
          OutboundWarehouse(code: w.code ?? '', name: w.name ?? ''),
      ].where((w) => w.code.isNotEmpty).toList(growable: false);
    } on DioException catch (e) {
      throw _toFailure(e);
    }
  }

  @override
  Future<PickingOrder> createOutgoing({
    required String warehouseCode,
    required String partnerCode,
    required List<OutboundMoveDraft> moves,
    String? remark,
  }) async {
    try {
      final dto = await _api.stockPickingService.createOutgoing(
        InventoryServiceV1CreateStockPickingRequest(
          data: InventoryServiceV1StockPicking(
            pickingType: InventoryServiceV1StockPicking$PickingType.outgoing,
            fromWarehouseCode: warehouseCode,
            partnerCode: partnerCode,
            remark: remark,
            moves: [
              for (final m in moves)
                InventoryServiceV1StockMove(
                  productCode: m.productCode,
                  plannedQuantity: '${m.plannedQuantity}',
                ),
            ],
          ),
        ),
      );
      return PickingOrder.fromDto(dto);
    } on DioException catch (e) {
      throw _toFailure(e);
    }
  }

  /// 将传输层 [DioException]（经统一拦截器封装）映射为领域 [OutboundFailure]。
  OutboundFailure _toFailure(DioException e) {
    final api = ApiException.fromDioError(e);
    switch (api.category) {
      case ApiExceptionCategory.auth:
        return const OutboundUnauthorizedFailure();
      case ApiExceptionCategory.business:
        // 404（单号不存在）与 409/400（状态机/FEFO 守卫）同属业务类细分。
        if (e.response?.statusCode == 404) {
          return const OutboundNotFoundFailure();
        }
        return const OutboundInvalidInputFailure();
      case ApiExceptionCategory.server:
      case ApiExceptionCategory.network:
        return const OutboundNetworkFailure();
      case ApiExceptionCategory.unknown:
        return const OutboundUnknownFailure();
    }
  }
}

/// 供 [init.dart] 注册时构造 [OutboundRepositoryImpl]。
OutboundRepositoryImpl createOutboundRepositoryImpl() {
  return OutboundRepositoryImpl(GetIt.instance<ApiClient>());
}
