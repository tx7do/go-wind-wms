package service

import (
	"context"
	"errors"
	"testing"

	"github.com/go-kratos/kratos/v2/log"
	"github.com/stretchr/testify/assert"
	"google.golang.org/grpc"
	"google.golang.org/protobuf/types/known/emptypb"

	asnV1 "go-wind-wms/api/gen/go/asn/service/v1"
)

// fakeAsnClient 只实现三态转换方法。
type fakeAsnClient struct {
	asnV1.AsnServiceClient

	err   error
	calls []string
	gotId int64
}

func (f *fakeAsnClient) record(name string, id int64) error {
	f.calls = append(f.calls, name)
	f.gotId = id
	return f.err
}

func (f *fakeAsnClient) Announce(
	_ context.Context, in *asnV1.AnnounceAsnRequest, _ ...grpc.CallOption,
) (*emptypb.Empty, error) {
	return &emptypb.Empty{}, f.record("announce", in.GetId())
}

func (f *fakeAsnClient) Cancel(
	_ context.Context, in *asnV1.CancelAsnRequest, _ ...grpc.CallOption,
) (*emptypb.Empty, error) {
	return &emptypb.Empty{}, f.record("cancel", in.GetId())
}

func (f *fakeAsnClient) Close(
	_ context.Context, in *asnV1.CloseAsnRequest, _ ...grpc.CallOption,
) (*emptypb.Empty, error) {
	return &emptypb.Empty{}, f.record("close", in.GetId())
}

func newTestAsnService(c *fakeAsnClient) *AsnService {
	return &AsnService{asnServiceClient: c, log: log.NewHelper(log.DefaultLogger)}
}

func TestAsnService_TransitionsForward(t *testing.T) {
	c := &fakeAsnClient{}
	svc := newTestAsnService(c)
	ctx := context.Background()

	_, err := svc.Announce(ctx, &asnV1.AnnounceAsnRequest{Id: 11})
	assert.NoError(t, err)
	_, err = svc.Cancel(ctx, &asnV1.CancelAsnRequest{Id: 12})
	assert.NoError(t, err)
	_, err = svc.Close(ctx, &asnV1.CloseAsnRequest{Id: 13})
	assert.NoError(t, err)

	assert.Equal(t, []string{"announce", "cancel", "close"}, c.calls)
}

func TestAsnService_TransitionsValidateId(t *testing.T) {
	c := &fakeAsnClient{}
	svc := newTestAsnService(c)
	ctx := context.Background()

	_, err := svc.Announce(ctx, nil)
	assert.Error(t, err)
	_, err = svc.Cancel(ctx, &asnV1.CancelAsnRequest{})
	assert.Error(t, err)
	_, err = svc.Close(ctx, nil)
	assert.Error(t, err)
	assert.Empty(t, c.calls, "参数非法时不应下发")
}

func TestAsnService_TransitionErrorPropagates(t *testing.T) {
	c := &fakeAsnClient{err: errors.New("boom")}

	_, err := newTestAsnService(c).Announce(context.Background(), &asnV1.AnnounceAsnRequest{Id: 1})
	assert.Error(t, err)
}
