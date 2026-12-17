package main

import (
	"context"

	"github.com/go-kratos/kratos/v2"
	"github.com/go-kratos/kratos/v2/transport/grpc"
	"github.com/tx7do/kratos-transport/transport/asynq"

	conf "github.com/tx7do/kratos-bootstrap/api/gen/go/conf/v1"
	"github.com/tx7do/kratos-bootstrap/bootstrap"

	_ "github.com/tx7do/kratos-bootstrap/registry/etcd"
	_ "github.com/tx7do/kratos-bootstrap/tracer"

	authenticationV1 "go-wind-wms/api/gen/go/authentication/service/v1"

	"go-wind-wms/pkg/netutil"
	"go-wind-wms/pkg/serviceid"
)

var version = "1.0.0"

// go build -ldflags "-X main.version=x.y.z"

func newApp(
	ctx *bootstrap.Context,
	gs *grpc.Server,
	as *asynq.Server,
) *kratos.App {
	return bootstrap.NewApp(
		ctx,
		gs,
		as,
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
			AppId:   serviceid.CoreService,
			Version: version,
		},
	)

	ctx.RegisterCustomConfig("Authenticator", &authenticationV1.AuthenticatorOptionWrapper{})

	return bootstrap.RunApp(ctx, initApp)
}

func main() {
	if err := runApp(); err != nil {
		panic(err)
	}
}
