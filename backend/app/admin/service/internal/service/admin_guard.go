package service

import (
	"context"

	"github.com/go-kratos/kratos/v2/log"

	adminV1 "go-wind-wms/api/gen/go/admin/service/v1"

	"go-wind-wms/pkg/middleware/auth"
)

// requireAdminOperator 管理动作闸门：非租户/平台管理员返回 Forbidden。
//
// 旗标 is_platform_admin / is_tenant_admin 由登录时按 DB 权限码置位、随令牌下发，
// 客户端不可伪造。路由级鉴权对「已登录即可访问」的接口是唯一闸门，而 authz 出厂
// 为 noop，故在服务内再判一次，用于建号、改角色、重置他人密码这类管理动作。
func requireAdminOperator(ctx context.Context, logger *log.Helper, resource string) error {
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return err
	}

	if operator.GetIsPlatformAdmin() || operator.GetIsTenantAdmin() {
		return nil
	}

	logger.Errorf("operator [%d] (tenant %d) is not a tenant/platform administrator, %s denied",
		operator.GetUserId(), operator.GetTenantId(), resource)

	return adminV1.ErrorForbidden("%s requires tenant or platform administrator privileges", resource)
}
