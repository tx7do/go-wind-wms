package data

import (
	"context"
	"testing"
	"time"

	"github.com/alicebob/miniredis/v2"
	"github.com/go-kratos/kratos/v2/log"
	"github.com/redis/go-redis/v9"
	"github.com/stretchr/testify/assert"

	conf "github.com/tx7do/kratos-bootstrap/api/gen/go/conf/v1"
	"github.com/tx7do/kratos-bootstrap/bootstrap"

	authenticationV1 "go-wind-wms/api/gen/go/authentication/service/v1"
)

func TestUserTokenCache_BasicOperations(t *testing.T) {
	// 启动内存 redis
	mr, err := miniredis.Run()
	assert.NoError(t, err)
	defer mr.Close()

	// 构造 redis client
	rdb := redis.NewClient(&redis.Options{
		Addr: mr.Addr(),
	})
	ctx := context.Background()

	// 最小 bootstrap cfg，用于构造 logger/context
	cfg := &conf.Bootstrap{
		Server: &conf.Server{
			Rest: &conf.Server_REST{
				Middleware: &conf.Middleware{
					Auth: &conf.Middleware_Auth{
						Method: "HS256",
						Key:    "some_api_key",
					},
				},
			},
		},
		Data: &conf.Data{
			Redis: &conf.Data_Redis{
				Addr: mr.Addr(),
			},
		},
	}
	bctx := bootstrap.NewContextWithParam(ctx, &conf.AppInfo{}, cfg, log.DefaultLogger)

	// 使用当前构造函数
	repo := NewUserTokenCache(bctx, rdb)
	assert.NotNil(t, repo)

	clientType := authenticationV1.ClientType_app
	var userId int64 = 123

	// 用于接收验证结果，避免重复短声明导致重定义
	var valid bool

	// access token 流程：使用 jti 作为字段名
	jtiAccess := "jti-1"
	accessValue := "access_token_1"
	err = repo.AddAccessToken(ctx, clientType, userId, jtiAccess, accessValue, 0)
	assert.NoError(t, err)

	// 注意：IsValidAccessToken 目前检查的是字段是否存在，因此传入 jti
	valid, err = repo.IsValidAccessToken(ctx, clientType, userId, jtiAccess, accessValue)
	assert.NoError(t, err)
	assert.True(t, valid)

	tokens := repo.GetAccessTokens(ctx, clientType, userId)
	assert.Contains(t, tokens, accessValue)

	// 删除（同样以 jti 作为字段）
	err = repo.RevokeAccessToken(ctx, clientType, userId, jtiAccess)
	assert.NoError(t, err)

	valid, err = repo.IsValidAccessToken(ctx, clientType, userId, jtiAccess, accessValue)
	assert.NoError(t, err)
	assert.False(t, valid)

	// refresh token 流程：使用 jti 作为字段名
	jtiRefresh := "rt-1"
	refreshValue := "refresh_token_1"
	err = repo.AddRefreshToken(ctx, clientType, userId, jtiRefresh, refreshValue, 0)
	assert.NoError(t, err)
	// 正确处理 IsValidRefreshToken 的 (bool, error) 返回值
	valid, err = repo.IsValidRefreshToken(ctx, clientType, userId, jtiRefresh, refreshValue)
	assert.NoError(t, err)
	assert.True(t, valid)
	rfs := repo.GetRefreshTokens(ctx, clientType, userId)
	assert.Contains(t, rfs, refreshValue)

	err = repo.RevokeRefreshToken(ctx, clientType, userId, jtiRefresh)
	assert.NoError(t, err)
	valid, err = repo.IsValidRefreshToken(ctx, clientType, userId, jtiRefresh, refreshValue)
	assert.NoError(t, err)
	assert.False(t, valid)

	// 黑名单（blocked token）流程
	blockJti := "jti-block"
	err = repo.AddBlockedAccessToken(ctx, blockJti, "test-reason", 0)
	assert.NoError(t, err)
	assert.True(t, repo.IsBlockedAccessToken(ctx, blockJti))

	err = repo.RevokeBlockedAccessToken(ctx, blockJti)
	assert.NoError(t, err)
	assert.False(t, repo.IsBlockedAccessToken(ctx, blockJti))

	// RevokeToken（清空用户所有 token），使用 AddTokenPair 添加一对
	pairJti := "pair-1"
	err = repo.AddTokenPair(ctx, clientType, userId, pairJti, "access2", "refresh2", 0, 0)
	assert.NoError(t, err)

	// 确认已加入
	valid, err = repo.IsValidAccessToken(ctx, clientType, userId, pairJti, "access2")
	assert.NoError(t, err)
	assert.True(t, valid)

	valid, err = repo.IsValidRefreshToken(ctx, clientType, userId, pairJti, "refresh2")
	assert.NoError(t, err)
	assert.True(t, valid)

	// 清空所有 token
	err = repo.RevokeToken(ctx, clientType, userId)
	assert.NoError(t, err)
	// 确认为空
	assert.Empty(t, repo.GetAccessTokens(ctx, clientType, userId))
	assert.Empty(t, repo.GetRefreshTokens(ctx, clientType, userId))

	// 额外：确认过期设置不会导致 panic（safety check）
	_ = repo.AddBlockedAccessToken(ctx, "tmp-jti", "r", 50*time.Millisecond)
}

func TestUserTokenCache_VerifyAndRevokeTokenPair(t *testing.T) {
	mr, err := miniredis.Run()
	assert.NoError(t, err)
	defer mr.Close()

	rdb := redis.NewClient(&redis.Options{Addr: mr.Addr()})
	ctx := context.Background()

	cfg := &conf.Bootstrap{
		Server: &conf.Server{
			Rest: &conf.Server_REST{
				Middleware: &conf.Middleware{
					Auth: &conf.Middleware_Auth{Method: "HS256", Key: "some_api_key"},
				},
			},
		},
		Data: &conf.Data{Redis: &conf.Data_Redis{Addr: mr.Addr()}},
	}
	bctx := bootstrap.NewContextWithParam(ctx, &conf.AppInfo{}, cfg, log.DefaultLogger)
	repo := NewUserTokenCache(bctx, rdb)

	clientType := authenticationV1.ClientType_app
	var userId int64 = 456
	jti := "jti-atomic"
	atVal := "access_atomic"
	rtVal := "refresh_atomic"

	// 添加令牌对
	err = repo.AddTokenPair(ctx, clientType, userId, jti, atVal, rtVal, 0, 0)
	assert.NoError(t, err)

	// 第一次原子验证并吊销：应成功
	valid, err := repo.VerifyAndRevokeTokenPair(ctx, clientType, userId, jti, rtVal)
	assert.NoError(t, err)
	assert.True(t, valid, "第一次验证应成功")

	// 验证旧 AT 仍在（轮换不再删旧 AT：多端并发轮换会互杀在用令牌），
	// 旧 RT 已删除，且原值进入宽限集合
	valid, err = repo.IsValidAccessToken(ctx, clientType, userId, jti, atVal)
	assert.NoError(t, err)
	assert.True(t, valid, "旧 Access Token 应保留至自身 TTL")

	valid, err = repo.IsValidRefreshToken(ctx, clientType, userId, jti, rtVal)
	assert.NoError(t, err)
	assert.False(t, valid, "旧 Refresh Token 应已被删除")

	assert.True(t, repo.IsGraceRefreshToken(ctx, clientType, userId, rtVal), "旧 RT 应进入宽限集合")

	// 第二次原子验证：应失败（已被吊销）
	valid, err = repo.VerifyAndRevokeTokenPair(ctx, clientType, userId, jti, rtVal)
	assert.NoError(t, err)
	assert.False(t, valid, "已吊销的 token 不应再次通过验证")

	// 测试值不匹配的情况
	err = repo.AddTokenPair(ctx, clientType, userId, jti, atVal, rtVal, 0, 0)
	assert.NoError(t, err)

	valid, err = repo.VerifyAndRevokeTokenPair(ctx, clientType, userId, jti, "wrong_token")
	assert.NoError(t, err)
	assert.False(t, valid, "值不匹配时验证应失败")

	// 验证令牌未被删除（因为验证失败了）
	valid, err = repo.IsValidRefreshToken(ctx, clientType, userId, jti, rtVal)
	assert.NoError(t, err)
	assert.True(t, valid, "验证失败时不应删除令牌")
}

// TestUserTokenCache_RevokeTokenByJti_PurgesLineage 踢下线须沿代际链删除
// 整条世系的 AT——轮换不再删旧 AT，只删当前 jti 会漏掉更早各代。
func TestUserTokenCache_RevokeTokenByJti_PurgesLineage(t *testing.T) {
	mr, err := miniredis.Run()
	assert.NoError(t, err)
	defer mr.Close()

	rdb := redis.NewClient(&redis.Options{Addr: mr.Addr()})
	ctx := context.Background()

	cfg := &conf.Bootstrap{
		Server: &conf.Server{
			Rest: &conf.Server_REST{
				Middleware: &conf.Middleware{
					Auth: &conf.Middleware_Auth{Method: "HS256", Key: "some_api_key"},
				},
			},
		},
		Data: &conf.Data{Redis: &conf.Data_Redis{Addr: mr.Addr()}},
	}
	bctx := bootstrap.NewContextWithParam(ctx, &conf.AppInfo{}, cfg, log.DefaultLogger)
	repo := NewUserTokenCache(bctx, rdb)

	clientType := authenticationV1.ClientType_app
	const userId int64 = 42

	// 三代会话：jti1 → jti2 → jti3，各代 AT 都还在 TTL 内
	for i, jti := range []string{"j1", "j2", "j3"} {
		terr := repo.AddTokenPair(ctx, clientType, userId, jti, "at"+jti, "rt"+jti, 0, 0)
		assert.NoError(t, terr)
		if i > 0 {
			prev := []string{"j1", "j2"}[i-1]
			assert.NoError(t, repo.AddTokenLineage(ctx, clientType, userId, jti, prev, 0))
		}
	}

	// 让 j2 走一次真实轮换，把 rtj2 推进宽限窗
	ok, err := repo.VerifyAndRevokeTokenPair(ctx, clientType, userId, "j2", "rtj2")
	assert.NoError(t, err)
	assert.True(t, ok)
	assert.True(t, repo.IsGraceRefreshToken(ctx, clientType, userId, "rtj2"))

	// 踢掉最新一代
	assert.NoError(t, repo.RevokeTokenByJti(ctx, clientType, userId, "j3"))

	// 宽限集合应一并清除，否则被踢前刚轮换掉的旧 RT 仍能换出新会话
	assert.False(t, repo.IsGraceRefreshToken(ctx, clientType, userId, "rtj2"))

	// 整条世系的 AT 都应被删
	for _, jti := range []string{"j1", "j2", "j3"} {
		valid, err := repo.IsValidAccessToken(ctx, clientType, userId, jti, "at"+jti)
		assert.NoError(t, err)
		assert.False(t, valid, "世系 AT %s 应被删除", jti)
	}
}
