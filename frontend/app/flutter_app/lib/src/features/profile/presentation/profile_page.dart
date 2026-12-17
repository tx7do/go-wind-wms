import 'dart:convert' show base64Encode;
import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import 'package:go_wind_wms/generated/api/app/service/v1/index.dart'
    show IdentityServiceV1User$Gender;
import 'package:go_wind_wms/generated/l10n.dart';
import 'package:go_wind_wms/src/features/profile/presentation/profile_cubit.dart';
import 'package:go_wind_wms/src/features/profile/presentation/profile_state.dart';

/// 个人中心页：资料展示 + 头像/昵称/性别编辑 + 改密 + 联系方式绑定 + 登出。
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProfileCubit>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(loc.profileTitle)),
      body: BlocConsumer<ProfileCubit, ProfileState>(
        listener: (context, state) {
          if (state is ProfileReady && state.message != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(_messageText(loc, state.message!))),
              );
            context.read<ProfileCubit>().clearMessage();
          } else if (state is ProfileFailureState) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(_messageText(loc, state.message))),
              );
          }
        },
        builder: (context, state) {
          if (state is ProfileReady) {
            return _buildReady(context, loc, state);
          }
          if (state is ProfileFailureState) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(loc.profileLoadFailed),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => context.read<ProfileCubit>().load(),
                    child: Text(loc.retry),
                  ),
                ],
              ),
            );
          }
          return const Center(child: CircularProgressIndicator());
        },
      ),
    );
  }

  Widget _buildReady(BuildContext context, S loc, ProfileReady state) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _buildHeader(context, loc, state),
        const SizedBox(height: 12),
        _buildInfoCard(context, loc, state),
        const SizedBox(height: 12),
        _buildActions(context, loc, state),
        const SizedBox(height: 12),
        FilledButton.tonal(
          style: FilledButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: state.busy ? null : () => _confirmLogout(context, loc),
          child: Text(loc.profileLogout),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, S loc, ProfileReady state) {
    final info = state.info;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            GestureDetector(
              onTap: state.busy ? null : () => _showAvatarSheet(context, loc),
              onLongPress:
                  state.busy || info.avatar == null || info.avatar!.isEmpty
                      ? null
                      : () => context.read<ProfileCubit>().deleteAvatar(),
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundImage: (info.avatar?.isNotEmpty ?? false)
                        ? NetworkImage(info.avatar!)
                        : null,
                    child: (info.avatar?.isNotEmpty ?? false)
                        ? null
                        : Text(
                            info.displayName.characters.first.toUpperCase(),
                            style: theme.textTheme.headlineSmall,
                          ),
                  ),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: CircleAvatar(
                      radius: 11,
                      backgroundColor: theme.colorScheme.primary,
                      child: const Icon(
                        Icons.edit,
                        size: 13,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.displayName,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    info.username,
                    style: theme.textTheme.bodySmall,
                  ),
                  if (info.tenantName?.isNotEmpty ?? false) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${loc.profileTenant}: ${info.tenantName}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context, S loc, ProfileReady state) {
    final info = state.info;
    return Card(
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.badge_outlined,
            label: loc.profileRealname,
            value: info.realname,
          ),
          _InfoRow(
            icon: Icons.face_outlined,
            label: loc.profileNickname,
            value: info.nickname,
            trailingAction: IconButton(
              icon: const Icon(Icons.edit, size: 18),
              onPressed: state.busy
                  ? null
                  : () => _showNicknameDialog(context, loc, info.nickname),
            ),
          ),
          _InfoRow(
            icon: Icons.wc_outlined,
            label: loc.profileGender,
            value: _genderLabel(loc, info.gender),
            trailingAction: IconButton(
              icon: const Icon(Icons.edit, size: 18),
              onPressed: state.busy
                  ? null
                  : () => _showGenderDialog(context, loc, info.gender),
            ),
          ),
          _ContactRow(
            icon: Icons.phone_outlined,
            label: loc.profileContactPhone,
            value: info.mobile,
            actionLabel: loc.profileBindPhone,
            enabled: !state.busy,
            onBind: () => _showBindDialog(context, loc, isPhone: true),
          ),
          _ContactRow(
            icon: Icons.mail_outlined,
            label: loc.profileContactEmail,
            value: info.email,
            actionLabel: loc.profileBindEmail,
            enabled: !state.busy,
            onBind: () => _showBindDialog(context, loc, isPhone: false),
          ),
          _InfoRow(
            icon: Icons.account_tree_outlined,
            label: loc.profileOrg,
            value: info.orgUnitName,
          ),
          _InfoRow(
            icon: Icons.work_outline,
            label: loc.profilePosition,
            value: info.positionNames.join(' / '),
          ),
          _InfoRow(
            icon: Icons.admin_panel_settings_outlined,
            label: loc.profileRoles,
            value: info.roleNames.join(' / '),
          ),
          _InfoRow(
            icon: Icons.history_outlined,
            label: loc.profileLastLogin,
            value: info.lastLoginAt,
          ),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context, S loc, ProfileReady state) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.lock_outline),
        title: Text(loc.profileChangePassword),
        trailing: const Icon(Icons.chevron_right),
        onTap: state.busy ? null : () => _showPasswordDialog(context, loc),
      ),
    );
  }

  // ---------- 交互 ----------

  void _showAvatarSheet(BuildContext context, S loc) {
    final cubit = context.read<ProfileCubit>();
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(loc.profileCamera),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _pickAndUpload(cubit, ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_outlined),
              title: Text(loc.profileGallery),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _pickAndUpload(cubit, ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(loc.profileDeleteAvatar),
              onTap: () {
                Navigator.of(sheetContext).pop();
                cubit.deleteAvatar();
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 选取图片（限制尺寸并压缩）→ base64 → 上传。
  Future<void> _pickAndUpload(ProfileCubit cubit, ImageSource source) async {
    final xfile = await _picker.pickImage(
      source: source,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 70,
    );
    if (xfile == null || !mounted) return;
    final bytes = await File(xfile.path).readAsBytes();
    if (!mounted) return;
    await context.read<ProfileCubit>().uploadAvatar(base64Encode(bytes));
  }

  void _showNicknameDialog(BuildContext context, S loc, String? current) {
    final controller = TextEditingController(text: current ?? '');
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(loc.profileNickname),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: loc.profileNickname,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () {
              final v = controller.text.trim();
              Navigator.of(dialogContext).pop();
              if (v.isNotEmpty && context.mounted) {
                context.read<ProfileCubit>().updateNickname(v);
              }
            },
            child: Text(loc.profileSave),
          ),
        ],
      ),
    );
  }

  void _showGenderDialog(
    BuildContext context,
    S loc,
    IdentityServiceV1User$Gender? current,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(loc.profileGender),
        children: [
          for (final g in IdentityServiceV1User$Gender.values)
            SimpleDialogOption(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.read<ProfileCubit>().updateGender(g);
              },
              child: Text(
                _genderLabel(loc, g),
                style: TextStyle(
                  fontWeight: g == current ? FontWeight.w700 : null,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showPasswordDialog(BuildContext context, S loc) {
    final oldController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(loc.profileChangePassword),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: loc.profileOldPassword,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: newController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: loc.profileNewPassword,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: confirmController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: loc.profileConfirmPassword,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () {
              final oldPw = oldController.text;
              final newPw = newController.text;
              if (newPw.isEmpty || newPw != confirmController.text) {
                ScaffoldMessenger.of(dialogContext)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(loc.profilePasswordMismatch)));
                return;
              }
              Navigator.of(dialogContext).pop();
              if (context.mounted) {
                context
                    .read<ProfileCubit>()
                    .changePassword(oldPassword: oldPw, newPassword: newPw);
              }
            },
            child: Text(loc.profileSave),
          ),
        ],
      ),
    );
  }

  /// 联系方式绑定两步流：输入手机/邮箱 → 发码 → 输入验证码 → 绑定。
  void _showBindDialog(BuildContext context, S loc, {required bool isPhone}) {
    final targetController = TextEditingController();
    final codeController = TextEditingController();
    final cubit = context.read<ProfileCubit>();
    bool codeSent = false;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(isPhone ? loc.profileBindPhone : loc.profileBindEmail),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: targetController,
                keyboardType:
                    isPhone ? TextInputType.phone : TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText:
                      isPhone ? loc.profileContactPhone : loc.profileContactEmail,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: codeController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: loc.profileVerificationCode,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () {
                      final target = targetController.text.trim();
                      if (target.isEmpty) return;
                      cubit.sendContactCode(target).then((ok) {
                        if (ok && dialogContext.mounted) {
                          setDialogState(() => codeSent = true);
                        }
                      });
                    },
                    child: Text(loc.profileSendCode),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(loc.cancel),
            ),
            FilledButton(
              onPressed: !codeSent
                  ? null
                  : () {
                      final target = targetController.text.trim();
                      final code = codeController.text.trim();
                      if (target.isEmpty || code.isEmpty) return;
                      Navigator.of(dialogContext).pop();
                      if (context.mounted) {
                        cubit.bindContact(
                          phoneOrEmail: target,
                          code: code,
                        );
                      }
                    },
              child: Text(loc.profileSave),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, S loc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(loc.profileLogout),
        content: Text(loc.profileLogoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(loc.profileLogout),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<ProfileCubit>().logout();
    }
  }

  String _genderLabel(S loc, IdentityServiceV1User$Gender? gender) {
    return switch (gender?.value) {
      'MALE' => loc.profileGenderMale,
      'FEMALE' => loc.profileGenderFemale,
      'SECRET' => loc.profileGenderSecret,
      _ => '—',
    };
  }

  String _messageText(S loc, String key) {
    return switch (key) {
      'profileSaved' => loc.profileSaved,
      'profilePasswordChanged' => loc.profilePasswordChanged,
      'profileCodeSent' => loc.profileCodeSent,
      'profileContactBound' => loc.profileContactBound,
      'profileInvalidInput' => loc.profileInvalidInput,
      'profileUnauthorized' => loc.profileUnauthorized,
      'profileNetwork' => loc.profileNetwork,
      _ => loc.profileUpdateFailed,
    };
  }
}

/// 只读资料行。
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final Widget? trailingAction;

  const _InfoRow({
    required this.icon,
    required this.label,
    this.value,
    this.trailingAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Text(label, style: theme.textTheme.bodyMedium),
          const Spacer(),
          Flexible(
            child: Text(
              (value?.isNotEmpty ?? false) ? value! : '—',
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ?trailingAction,
        ],
      ),
    );
  }
}

/// 联系方式行（未绑定显示绑定按钮）。
class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final String actionLabel;
  final bool enabled;
  final VoidCallback onBind;

  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.actionLabel,
    required this.enabled,
    required this.onBind,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bound = value?.isNotEmpty ?? false;
    final loc = S.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Text(label, style: theme.textTheme.bodyMedium),
          const Spacer(),
          Text(
            bound ? value! : loc.profileUnbound,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: bound
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.error,
            ),
          ),
          const SizedBox(width: 8),
          if (!bound)
            TextButton(
              onPressed: enabled ? onBind : null,
              child: Text(actionLabel),
            ),
        ],
      ),
    );
  }
}
