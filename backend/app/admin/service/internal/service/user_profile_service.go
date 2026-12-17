package service

import (
	"context"

	"github.com/go-kratos/kratos/v2/log"
	"github.com/tx7do/go-utils/trans"
	"github.com/tx7do/kratos-bootstrap/bootstrap"
	"google.golang.org/genproto/protobuf/field_mask"
	"google.golang.org/protobuf/types/known/emptypb"

	adminV1 "go-wind-wms/api/gen/go/admin/service/v1"
	authenticationV1 "go-wind-wms/api/gen/go/authentication/service/v1"
	identityV1 "go-wind-wms/api/gen/go/identity/service/v1"
	permissionV1 "go-wind-wms/api/gen/go/permission/service/v1"

	"go-wind-wms/pkg/middleware/auth"
)

type UserProfileService struct {
	adminV1.UserProfileServiceHTTPServer

	log *log.Helper

	userServiceClient     identityV1.UserServiceClient
	tenantServiceClient   identityV1.TenantServiceClient
	orgUnitServiceClient  identityV1.OrgUnitServiceClient
	positionServiceClient identityV1.PositionServiceClient

	roleServiceClient permissionV1.RoleServiceClient

	userCredentialServiceClient authenticationV1.UserCredentialServiceClient
}

func NewUserProfileService(
	ctx *bootstrap.Context,
	userServiceClient identityV1.UserServiceClient,
	tenantServiceClient identityV1.TenantServiceClient,
	orgUnitServiceClient identityV1.OrgUnitServiceClient,
	positionServiceClient identityV1.PositionServiceClient,
	roleServiceClient permissionV1.RoleServiceClient,
	userCredentialServiceClient authenticationV1.UserCredentialServiceClient,
) *UserProfileService {
	return &UserProfileService{
		log:                         ctx.NewLoggerHelper("user-profile/service/admin-service"),
		userServiceClient:           userServiceClient,
		tenantServiceClient:         tenantServiceClient,
		orgUnitServiceClient:        orgUnitServiceClient,
		positionServiceClient:       positionServiceClient,
		roleServiceClient:           roleServiceClient,
		userCredentialServiceClient: userCredentialServiceClient,
	}
}

func (s *UserProfileService) GetUser(ctx context.Context, _ *emptypb.Empty) (*identityV1.User, error) {
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return nil, err
	}

	resp, err := s.userServiceClient.Get(ctx, &identityV1.GetUserRequest{
		QueryBy: &identityV1.GetUserRequest_Id{
			Id: operator.UserId,
		},
	})
	if err != nil {
		return nil, err
	}

	return resp, nil
}

// UpdateUser 自服务资料更新（/me）。
//
// /me 是全仓唯一「任何登录用户都能调」的写入口，而它复用的 UpdateUserRequest.Data
// 是完整 User 消息（含 RoleIds/Status/LockedUntil/TenantId 等特权字段），repo 层
// 「无 field-mask 视为全量更新」：此前客户端不传 mask 就能用 {"data":{"roleId":1}}
// 给自己绑定任意角色（platform:admin 种子恒为 id=1），刷新令牌后全部平台闸门失效。
// 故这里显式重建仅含资料字段的 Data 并强制 field-mask，关联/状态/租户字段一律剥离。
func (s *UserProfileService) UpdateUser(ctx context.Context, req *identityV1.UpdateUserRequest) (*emptypb.Empty, error) {
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return nil, err
	}

	data := &identityV1.User{Id: trans.Ptr(operator.UserId)}
	mask := &field_mask.FieldMask{}
	addField := func(path string, set bool) {
		if set {
			mask.Paths = append(mask.Paths, path)
		}
	}
	if src := req.GetData(); src != nil {
		data.Nickname = src.Nickname
		addField("nickname", src.Nickname != nil)
		data.Realname = src.Realname
		addField("realname", src.Realname != nil)
		data.Avatar = src.Avatar
		addField("avatar", src.Avatar != nil)
		data.Email = src.Email
		addField("email", src.Email != nil)
		data.Mobile = src.Mobile
		addField("mobile", src.Mobile != nil)
		data.Telephone = src.Telephone
		addField("telephone", src.Telephone != nil)
		data.Gender = src.Gender
		addField("gender", src.Gender != nil)
		data.Region = src.Region
		addField("region", src.Region != nil)
		data.Address = src.Address
		addField("address", src.Address != nil)
		data.Description = src.Description
		addField("description", src.Description != nil)
		data.Remark = src.Remark
		addField("remark", src.Remark != nil)
	}

	return s.userServiceClient.Update(ctx, &identityV1.UpdateUserRequest{
		Id:         operator.UserId,
		Data:       data,
		UpdateMask: mask,
	})
}

func (s *UserProfileService) ChangePassword(ctx context.Context, req *identityV1.ChangePasswordRequest) (*emptypb.Empty, error) {
	// 获取操作人信息
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return nil, err
	}

	return s.userCredentialServiceClient.ChangeCredential(ctx, &authenticationV1.ChangeCredentialRequest{
		IdentityType:  authenticationV1.UserCredential_USERNAME,
		Identifier:    operator.GetUsername(),
		OldCredential: req.GetOldPassword(),
		NewCredential: req.GetNewPassword(),
	})
}

// UploadAvatar 上传当前用户头像（委派核心 UserService，核心负责 MinIO 上传 + 写回 user.avatar）。
func (s *UserProfileService) UploadAvatar(ctx context.Context, req *identityV1.UploadAvatarRequest) (*identityV1.UploadAvatarResponse, error) {
	return s.userServiceClient.UploadAvatar(ctx, req)
}

// DeleteAvatar 删除当前用户头像（委派核心 UserService 清空 user.avatar）。
func (s *UserProfileService) DeleteAvatar(ctx context.Context, req *emptypb.Empty) (*emptypb.Empty, error) {
	return s.userServiceClient.DeleteAvatar(ctx, req)
}

// BindContact 绑定手机号码/邮箱（委派核心 UserService：校验验证码后写回 user.mobile/email）。
func (s *UserProfileService) BindContact(ctx context.Context, req *identityV1.BindContactRequest) (*emptypb.Empty, error) {
	return s.userServiceClient.BindContact(ctx, req)
}

// VerifyContact 验证手机号码/邮箱（委派核心 UserService：发送验证码并建立会话）。
func (s *UserProfileService) VerifyContact(ctx context.Context, req *identityV1.VerifyContactRequest) (*emptypb.Empty, error) {
	return s.userServiceClient.VerifyContact(ctx, req)
}
