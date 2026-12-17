package service

import (
	"context"
	"errors"
	"testing"
	"time"

	"github.com/go-kratos/kratos/v2/log"
	paginationV1 "github.com/tx7do/go-crud/api/gen/go/pagination/v1"
	"github.com/stretchr/testify/assert"
	"github.com/tx7do/go-utils/trans"
	"google.golang.org/grpc"
	"google.golang.org/protobuf/types/known/emptypb"
	"google.golang.org/protobuf/types/known/timestamppb"

	inventoryV1 "go-wind-wms/api/gen/go/inventory/service/v1"
)

// fakePickingClient 只实现 CreateOutgoing 用到的三个方法，其余经嵌入接口
// 留空（调用即 panic，够用）。
type fakePickingClient struct {
	inventoryV1.StockPickingServiceClient

	createErr error
	listErr   error
	items     []*inventoryV1.StockPicking

	created *inventoryV1.CreateStockPickingRequest
	gotBy   string
}

func (f *fakePickingClient) Create(
	_ context.Context, in *inventoryV1.CreateStockPickingRequest, _ ...grpc.CallOption,
) (*emptypb.Empty, error) {
	f.created = in
	return &emptypb.Empty{}, f.createErr
}

func (f *fakePickingClient) List(
	_ context.Context, _ *paginationV1.PagingRequest, _ ...grpc.CallOption,
) (*inventoryV1.ListStockPickingResponse, error) {
	return &inventoryV1.ListStockPickingResponse{Items: f.items}, f.listErr
}

func (f *fakePickingClient) GetStockPickingByNumber(
	_ context.Context, in *inventoryV1.GetStockPickingByNumberRequest, _ ...grpc.CallOption,
) (*inventoryV1.StockPicking, error) {
	f.gotBy = in.GetNumber()
	return &inventoryV1.StockPicking{PickingNumber: trans.Ptr(in.GetNumber())}, nil
}

func newTestPickingService(c *fakePickingClient) *StockPickingService {
	return &StockPickingService{
		stockPickingServiceClient: c,
		log:                       log.NewHelper(log.DefaultLogger),
	}
}

func outgoingReq(partner string) *inventoryV1.CreateStockPickingRequest {
	return &inventoryV1.CreateStockPickingRequest{
		Data: &inventoryV1.StockPicking{PartnerCode: trans.Ptr(partner)},
	}
}

func TestCreateOutgoing_ForcesOutgoingType(t *testing.T) {
	c := &fakePickingClient{items: []*inventoryV1.StockPicking{
		{Id: trans.Ptr[int64](1), PickingNumber: trans.Ptr("PK1"),
			PickingType: inventoryV1.StockPicking_OUTGOING.Enum(), PartnerCode: trans.Ptr("C1"),
			CreatedAt: timestamppb.New(time.Now())},
	}}
	_, err := newTestPickingService(c).CreateOutgoing(context.Background(), outgoingReq("C1"))
	assert.NoError(t, err)
	assert.Equal(t, inventoryV1.StockPicking_OUTGOING, c.created.GetData().GetPickingType(),
		"调用方传入的类型应被强制为 OUTGOING")
}

func TestCreateOutgoing_PicksNewestMatchingPicking(t *testing.T) {
	now := time.Now()
	old := now.Add(-time.Hour)

	c := &fakePickingClient{items: []*inventoryV1.StockPicking{
		// 干扰项：类型不符
		{Id: trans.Ptr[int64](90), PickingNumber: trans.Ptr("PK90"),
			PickingType: inventoryV1.StockPicking_INTERNAL.Enum(), PartnerCode: trans.Ptr("C1"),
			CreatedAt: timestamppb.New(now)},
		// 干扰项：客户不符
		{Id: trans.Ptr[int64](95), PickingNumber: trans.Ptr("PK95"),
			PickingType: inventoryV1.StockPicking_OUTGOING.Enum(), PartnerCode: trans.Ptr("OTHER"),
			CreatedAt: timestamppb.New(now)},
		// 干扰项：时间窗外（回查开始前 1s 以上）
		{Id: trans.Ptr[int64](99), PickingNumber: trans.Ptr("PK99"),
			PickingType: inventoryV1.StockPicking_OUTGOING.Enum(), PartnerCode: trans.Ptr("C1"),
			CreatedAt: timestamppb.New(old)},
		// 命中项：id 较大
		{Id: trans.Ptr[int64](100), PickingNumber: trans.Ptr("PK100"),
			PickingType: inventoryV1.StockPicking_OUTGOING.Enum(), PartnerCode: trans.Ptr("C1"),
			CreatedAt: timestamppb.New(now)},
		// 命中项：id 较小，应被淘汰
		{Id: trans.Ptr[int64](101), PickingNumber: trans.Ptr("PK101"),
			PickingType: inventoryV1.StockPicking_OUTGOING.Enum(), PartnerCode: trans.Ptr("C1"),
			CreatedAt: timestamppb.New(now)},
	}}

	_, err := newTestPickingService(c).CreateOutgoing(context.Background(), outgoingReq("C1"))
	assert.NoError(t, err)
	assert.Equal(t, "PK101", c.gotBy, "应取最新（id 最大）的匹配单据再按单号回查")
}

func TestCreateOutgoing_NoMatch(t *testing.T) {
	c := &fakePickingClient{items: []*inventoryV1.StockPicking{
		{PickingType: inventoryV1.StockPicking_INTERNAL.Enum(), PartnerCode: trans.Ptr("C1")},
	}}

	_, err := newTestPickingService(c).CreateOutgoing(context.Background(), outgoingReq("C1"))
	assert.Error(t, err)
}

func TestCreateOutgoing_CreateErrorPropagates(t *testing.T) {
	c := &fakePickingClient{createErr: errors.New("boom")}

	_, err := newTestPickingService(c).CreateOutgoing(context.Background(), outgoingReq("C1"))
	assert.Error(t, err)
	assert.Empty(t, c.gotBy, "创建失败不应继续回查")
}

func TestCreateOutgoing_InvalidRequest(t *testing.T) {
	svc := newTestPickingService(&fakePickingClient{})

	_, err := svc.CreateOutgoing(context.Background(), nil)
	assert.Error(t, err)

	_, err = svc.CreateOutgoing(context.Background(), &inventoryV1.CreateStockPickingRequest{})
	assert.Error(t, err)
}
