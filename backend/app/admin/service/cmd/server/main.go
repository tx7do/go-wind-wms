package main

import (
	"context"

	"github.com/go-kratos/kratos/v2"
	"github.com/go-kratos/kratos/v2/transport/grpc"
	"github.com/go-kratos/kratos/v2/transport/http"

	"github.com/tx7do/kratos-transport/transport/sse"

	conf "github.com/tx7do/kratos-bootstrap/api/gen/go/conf/v1"
	"github.com/tx7do/kratos-bootstrap/bootstrap"
	_ "github.com/tx7do/kratos-bootstrap/registry/etcd"
	_ "github.com/tx7do/kratos-bootstrap/tracer"

	"go-wind-wms/pkg/netutil"
	"go-wind-wms/pkg/serviceid"
)

var version = "1.0.0"

// go build -ldflags "-X main.version=x.y.z"

func newApp(
	ctx *bootstrap.Context,
	hs *http.Server,
	gs *grpc.Server,
	ss *sse.Server,
) *kratos.App {
	return bootstrap.NewApp(ctx,
		hs,
		gs,
		ss,
	)
}

func runApp() error {
	// 可信代理链：审计 IP 与登录限流取真实客户端 IP 的依据。
	// 未配置 GOWIND_TRUSTED_PROXIES 时 XFF 一律不信任（直连部署防伪造）。
	netutil.SetTrustedProxiesFromEnv()

	ctx := bootstrap.NewContext(
		context.Background(),
		&conf.AppInfo{
			Project: serviceid.ProjectName,
			AppId:   serviceid.AdminService,
			Version: version,
		},
	)
	return bootstrap.RunApp(ctx, initApp)
}

func main() {
	if err := runApp(); err != nil {
		panic(err)
	}
}
