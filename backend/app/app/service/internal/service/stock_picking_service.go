package service

import (
	"context"
	"time"

	"github.com/go-kratos/kratos/v2/log"
	paginationV1 "github.com/tx7do/go-crud/api/gen/go/pagination/v1"
	"github.com/tx7do/kratos-bootstrap/bootstrap"
	"google.golang.org/protobuf/types/known/emptypb"

	appV1 "go-wind-wms/api/gen/go/app/service/v1"
	"github.com/tx7do/go-utils/trans"
	inventoryV1 "go-wind-wms/api/gen/go/inventory/service/v1"
)

type StockPickingService struct {
	appV1.StockPickingServiceHTTPServer

	stockPickingServiceClient inventoryV1.StockPickingServiceClient

	log *log.Helper
}

func NewStockPickingService(
	ctx *bootstrap.Context,
	stockPickingServiceClient inventoryV1.StockPickingServiceClient,
) *StockPickingService {
	return &StockPickingService{
		log:                       ctx.NewLoggerHelper("stock_picking/service/app-service"),
		stockPickingServiceClient: stockPickingServiceClient,
	}
}

func (s *StockPickingService) List(ctx context.Context, req *paginationV1.PagingRequest) (*inventoryV1.ListStockPickingResponse, error) {
	return s.stockPickingServiceClient.List(ctx, req)
}

func (s *StockPickingService) Get(ctx context.Context, req *inventoryV1.GetStockPickingRequest) (*inventoryV1.StockPicking, error) {
	return s.stockPickingServiceClient.Get(ctx, req)
}

// GetStockPickingByNumber 按拣货单号查单（PDA 扫码入口）。
func (s *StockPickingService) GetStockPickingByNumber(ctx context.Context, req *inventoryV1.GetStockPickingByNumberRequest) (*inventoryV1.StockPicking, error) {
	if req == nil || req.GetNumber() == "" {
		return nil, appV1.ErrorBadRequest("invalid parameter")
	}
	return s.stockPickingServiceClient.GetStockPickingByNumber(ctx, req)
}

func (s *StockPickingService) Create(ctx context.Context, req *inventoryV1.CreateStockPickingRequest) (*emptypb.Empty, error) {
	return s.stockPickingServiceClient.Create(ctx, req)
}

func (s *StockPickingService) Confirm(ctx context.Context, req *inventoryV1.ConfirmStockPickingRequest) (*emptypb.Empty, error) {
	return s.stockPickingServiceClient.Confirm(ctx, req)
}

func (s *StockPickingService) Validate(ctx context.Context, req *inventoryV1.ValidateStockPickingRequest) (*emptypb.Empty, error) {
	return s.stockPickingServiceClient.Validate(ctx, req)
}

func (s *StockPickingService) Cancel(ctx context.Context, req *inventoryV1.CancelStockPickingRequest) (*emptypb.Empty, error) {
	return s.stockPickingServiceClient.Cancel(ctx, req)
}


// CreateOutgoing 新建出库单并回传完整单据。
//
// 底层 Create 只返回 Empty 拿不到新单；拣货单号由仓库层按毫秒时间戳生成
// （PK<ms>），故创建后按单号精确回查。
func (s *StockPickingService) CreateOutgoing(ctx context.Context, req *inventoryV1.CreateStockPickingRequest) (*inventoryV1.StockPicking, error) {
	if req == nil || req.Data == nil {
		return nil, appV1.ErrorBadRequest("invalid parameter")
	}
	req.Data.PickingType = inventoryV1.StockPicking_OUTGOING.Enum()

	// 以创建瞬间为界：单号 PK<ms> 必然 >= 此刻（允许 1s 时钟回拨余量）。
	from := time.Now().UnixMilli() - 1000

	if _, err := s.stockPickingServiceClient.Create(ctx, req); err != nil {
		return nil, err
	}

	resp, err := s.stockPickingServiceClient.List(ctx, &paginationV1.PagingRequest{PageSize: trans.Ptr(uint32(20))})
	if err != nil {
		return nil, err
	}
	var latest *inventoryV1.StockPicking
	for _, p := range resp.GetItems() {
		if p.GetPickingType() != inventoryV1.StockPicking_OUTGOING {
			continue
		}
		if p.GetPartnerCode() != req.Data.GetPartnerCode() {
			continue
		}
		if p.GetCreatedAt() != nil && p.GetCreatedAt().AsTime().UnixMilli() < from {
			continue
		}
		if latest == nil || p.GetId() > latest.GetId() {
			latest = p
		}
	}
	if latest == nil {
		return nil, appV1.ErrorInternalServerError("created picking not found")
	}
	return s.stockPickingServiceClient.GetStockPickingByNumber(ctx,
		&inventoryV1.GetStockPickingByNumberRequest{Number: latest.GetPickingNumber()})
}
