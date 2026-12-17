package service

import (
	"context"
	"testing"

	"github.com/go-kratos/kratos/v2/log"
	"github.com/stretchr/testify/assert"
	"github.com/tx7do/go-utils/trans"

	authenticationV1 "go-wind-wms/api/gen/go/authentication/service/v1"

	"go-wind-wms/pkg/middleware/auth"
)

func guardCtx(platformAdmin, tenantAdmin bool) context.Context {
	return auth.NewContext(context.Background(), &authenticationV1.UserTokenPayload{
		UserId:          7,
		TenantId:        trans.Ptr[int64](3),
		IsPlatformAdmin: trans.Ptr(platformAdmin),
		IsTenantAdmin:   trans.Ptr(tenantAdmin),
	})
}

func TestRequireAdminOperator_AllowsAdmins(t *testing.T) {
	logger := log.NewHelper(log.DefaultLogger)

	assert.NoError(t, requireAdminOperator(guardCtx(true, false), logger, "test"))
	assert.NoError(t, requireAdminOperator(guardCtx(false, true), logger, "test"))
}

func TestRequireAdminOperator_DeniesPlainUser(t *testing.T) {
	logger := log.NewHelper(log.DefaultLogger)

	err := requireAdminOperator(guardCtx(false, false), logger, "test")
	assert.Error(t, err)
}

func TestRequireAdminOperator_NoOperator(t *testing.T) {
	logger := log.NewHelper(log.DefaultLogger)

	assert.Error(t, requireAdminOperator(context.Background(), logger, "test"))
}
