// GENERATED CODE - DO NOT MODIFY BY HAND
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'intl/messages_all.dart';

// **************************************************************************
// Generator: Flutter Intl IDE plugin
// Made by Localizely
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, lines_longer_than_80_chars
// ignore_for_file: join_return_with_assignment, prefer_final_in_for_each
// ignore_for_file: avoid_redundant_argument_values, avoid_escaping_inner_quotes

class S {
  S();

  static S? _current;

  static S get current {
    assert(
      _current != null,
      'No instance of S was loaded. Try to initialize the S delegate before accessing S.current.',
    );
    return _current!;
  }

  static const AppLocalizationDelegate delegate = AppLocalizationDelegate();

  static Future<S> load(Locale locale) {
    final name = (locale.countryCode?.isEmpty ?? false)
        ? locale.languageCode
        : locale.toString();
    final localeName = Intl.canonicalizedLocale(name);
    return initializeMessages(localeName).then((_) {
      Intl.defaultLocale = localeName;
      final instance = S();
      S._current = instance;

      return instance;
    });
  }

  static S of(BuildContext context) {
    final instance = S.maybeOf(context);
    assert(
      instance != null,
      'No instance of S present in the widget tree. Did you add S.delegate in localizationsDelegates?',
    );
    return instance!;
  }

  static S? maybeOf(BuildContext context) {
    return Localizations.of<S>(context, S);
  }

  /// `批次余量`
  String get lotSection {
    return Intl.message('批次余量', name: 'lotSection', desc: '', args: []);
  }

  /// `效期`
  String get lotExpiry {
    return Intl.message('效期', name: 'lotExpiry', desc: '', args: []);
  }

  /// `不限期`
  String get lotNoExpiry {
    return Intl.message('不限期', name: 'lotNoExpiry', desc: '', args: []);
  }

  /// `余量`
  String get lotRemaining {
    return Intl.message('余量', name: 'lotRemaining', desc: '', args: []);
  }

  /// `正常`
  String get lotNormal {
    return Intl.message('正常', name: 'lotNormal', desc: '', args: []);
  }

  /// `临期`
  String get lotExpiring {
    return Intl.message('临期', name: 'lotExpiring', desc: '', args: []);
  }

  /// `过期`
  String get lotExpired {
    return Intl.message('过期', name: 'lotExpired', desc: '', args: []);
  }

  /// `GoWind WMS`
  String get appName {
    return Intl.message('GoWind WMS', name: 'appName', desc: '', args: []);
  }

  /// `登录`
  String get login {
    return Intl.message('登录', name: 'login', desc: '', args: []);
  }

  /// `登录后享受更多功能`
  String get loginForMore {
    return Intl.message('登录后享受更多功能', name: 'loginForMore', desc: '', args: []);
  }

  /// `外观设置`
  String get appearance {
    return Intl.message('外观设置', name: 'appearance', desc: '', args: []);
  }

  /// `语言`
  String get language {
    return Intl.message('语言', name: 'language', desc: '', args: []);
  }

  /// `主题色`
  String get themeColor {
    return Intl.message('主题色', name: 'themeColor', desc: '', args: []);
  }

  /// `深色模式`
  String get darkMode {
    return Intl.message('深色模式', name: 'darkMode', desc: '', args: []);
  }

  /// `浅色`
  String get light {
    return Intl.message('浅色', name: 'light', desc: '', args: []);
  }

  /// `跟随系统`
  String get followSystem {
    return Intl.message('跟随系统', name: 'followSystem', desc: '', args: []);
  }

  /// `深色`
  String get dark {
    return Intl.message('深色', name: 'dark', desc: '', args: []);
  }

  /// `发生错误！`
  String get errorOccurred {
    return Intl.message('发生错误！', name: 'errorOccurred', desc: '', args: []);
  }

  /// `页面未找到`
  String get pageNotFound {
    return Intl.message('页面未找到', name: 'pageNotFound', desc: '', args: []);
  }

  /// `抱歉，您访问的页面不存在或已被移动。`
  String get pageNotFoundDesc {
    return Intl.message(
      '抱歉，您访问的页面不存在或已被移动。',
      name: 'pageNotFoundDesc',
      desc: '',
      args: [],
    );
  }

  /// `返回首页`
  String get backToHome {
    return Intl.message('返回首页', name: 'backToHome', desc: '', args: []);
  }

  /// `用户名`
  String get username {
    return Intl.message('用户名', name: 'username', desc: '', args: []);
  }

  /// `密码`
  String get password {
    return Intl.message('密码', name: 'password', desc: '', args: []);
  }

  /// `请输入用户名`
  String get usernameHint {
    return Intl.message('请输入用户名', name: 'usernameHint', desc: '', args: []);
  }

  /// `请输入密码`
  String get passwordHint {
    return Intl.message('请输入密码', name: 'passwordHint', desc: '', args: []);
  }

  /// `登录`
  String get loginButton {
    return Intl.message('登录', name: 'loginButton', desc: '', args: []);
  }

  /// `登录成功`
  String get loginSuccess {
    return Intl.message('登录成功', name: 'loginSuccess', desc: '', args: []);
  }

  /// `登录失败，请检查用户名和密码`
  String get loginFailed {
    return Intl.message(
      '登录失败，请检查用户名和密码',
      name: 'loginFailed',
      desc: '',
      args: [],
    );
  }

  /// `退出登录`
  String get logout {
    return Intl.message('退出登录', name: 'logout', desc: '', args: []);
  }

  /// `取消`
  String get cancel {
    return Intl.message('取消', name: 'cancel', desc: '', args: []);
  }

  /// `确定`
  String get confirm {
    return Intl.message('确定', name: 'confirm', desc: '', args: []);
  }

  /// `租户编号`
  String get tenantCode {
    return Intl.message('租户编号', name: 'tenantCode', desc: '', args: []);
  }

  /// `留空表示平台登录`
  String get tenantCodeHint {
    return Intl.message('留空表示平台登录', name: 'tenantCodeHint', desc: '', args: []);
  }

  /// `看板`
  String get navDashboard {
    return Intl.message('看板', name: 'navDashboard', desc: '', args: []);
  }

  /// `审批`
  String get navApproval {
    return Intl.message('审批', name: 'navApproval', desc: '', args: []);
  }

  /// `仓储`
  String get navWms {
    return Intl.message('仓储', name: 'navWms', desc: '', args: []);
  }

  /// `我的`
  String get navProfile {
    return Intl.message('我的', name: 'navProfile', desc: '', args: []);
  }

  /// `模块开发中`
  String get comingSoon {
    return Intl.message('模块开发中', name: 'comingSoon', desc: '', args: []);
  }

  /// `加载失败`
  String get loadFailed {
    return Intl.message('加载失败', name: 'loadFailed', desc: '', args: []);
  }

  /// `同步失败的作业`
  String get offlineFailedTitle {
    return Intl.message('同步失败的作业', name: 'offlineFailedTitle', desc: '', args: []);
  }

  /// `没有失败的作业`
  String get offlineFailedEmpty {
    return Intl.message('没有失败的作业', name: 'offlineFailedEmpty', desc: '', args: []);
  }

  /// `重新排队`
  String get offlineFailedRetry {
    return Intl.message('重新排队', name: 'offlineFailedRetry', desc: '', args: []);
  }

  /// `丢弃`
  String get offlineFailedDiscard {
    return Intl.message('丢弃', name: 'offlineFailedDiscard', desc: '', args: []);
  }

  /// `被服务端拒绝的作业不会自动重试，请确认后重新排队或丢弃。`
  String get offlineFailedHint {
    return Intl.message('被服务端拒绝的作业不会自动重试，请确认后重新排队或丢弃。', name: 'offlineFailedHint', desc: '', args: []);
  }

  /// `库内移库`
  String get offlineOpInternalTransfer {
    return Intl.message('库内移库', name: 'offlineOpInternalTransfer', desc: '', args: []);
  }

  /// `盘点`
  String get offlineOpStocktake {
    return Intl.message('盘点', name: 'offlineOpStocktake', desc: '', args: []);
  }

  /// `收货`
  String get offlineOpAsnReceive {
    return Intl.message('收货', name: 'offlineOpAsnReceive', desc: '', args: []);
  }

  /// `上架`
  String get offlineOpAsnPutaway {
    return Intl.message('上架', name: 'offlineOpAsnPutaway', desc: '', args: []);
  }

  /// `宣告到货`
  String get offlineOpAsnAnnounce {
    return Intl.message(
      '宣告到货',
      name: 'offlineOpAsnAnnounce',
      desc: '',
      args: [],
    );
  }

  /// `取消单据`
  String get offlineOpAsnCancel {
    return Intl.message(
      '取消单据',
      name: 'offlineOpAsnCancel',
      desc: '',
      args: [],
    );
  }

  /// `完结单据`
  String get offlineOpAsnClose {
    return Intl.message(
      '完结单据',
      name: 'offlineOpAsnClose',
      desc: '',
      args: [],
    );
  }

  /// `出库确认`
  String get offlineOpOutboundConfirm {
    return Intl.message('出库确认', name: 'offlineOpOutboundConfirm', desc: '', args: []);
  }

  /// `出库校验`
  String get offlineOpOutboundValidate {
    return Intl.message('出库校验', name: 'offlineOpOutboundValidate', desc: '', args: []);
  }

  /// `确认丢弃这条作业？`
  String get offlineDiscardConfirm {
    return Intl.message('确认丢弃这条作业？', name: 'offlineDiscardConfirm', desc: '', args: []);
  }

  /// `查看失败`
  String get offlineViewFailed {
    return Intl.message('查看失败', name: 'offlineViewFailed', desc: '', args: []);
  }

  /// `重试`
  String get retry {
    return Intl.message('重试', name: 'retry', desc: '', args: []);
  }

  /// `暂无可用仓库`
  String get noWarehouse {
    return Intl.message('暂无可用仓库', name: 'noWarehouse', desc: '', args: []);
  }

  /// `选择仓库`
  String get selectWarehouse {
    return Intl.message('选择仓库', name: 'selectWarehouse', desc: '', args: []);
  }

  /// `输入/扫描 SKU`
  String get skuCodeHint {
    return Intl.message('输入/扫描 SKU', name: 'skuCodeHint', desc: '', args: []);
  }

  /// `查询`
  String get lookup {
    return Intl.message('查询', name: 'lookup', desc: '', args: []);
  }

  /// `未找到该 SKU 的库存记录`
  String get lookupMiss {
    return Intl.message(
      '未找到该 SKU 的库存记录',
      name: 'lookupMiss',
      desc: '',
      args: [],
    );
  }

  /// `查询失败`
  String get lookupFailed {
    return Intl.message('查询失败', name: 'lookupFailed', desc: '', args: []);
  }

  /// `可用`
  String get statusAvailable {
    return Intl.message('可用', name: 'statusAvailable', desc: '', args: []);
  }

  /// `锁定`
  String get statusLocked {
    return Intl.message('锁定', name: 'statusLocked', desc: '', args: []);
  }

  /// `隔离`
  String get statusQuarantined {
    return Intl.message('隔离', name: 'statusQuarantined', desc: '', args: []);
  }

  /// `当前库存`
  String get inventoryQuantity {
    return Intl.message('当前库存', name: 'inventoryQuantity', desc: '', args: []);
  }

  /// `入库`
  String get inbound {
    return Intl.message('入库', name: 'inbound', desc: '', args: []);
  }

  /// `出库`
  String get outbound {
    return Intl.message('出库', name: 'outbound', desc: '', args: []);
  }

  /// `数量`
  String get quantityLabel {
    return Intl.message('数量', name: 'quantityLabel', desc: '', args: []);
  }

  /// `备注`
  String get remarkLabel {
    return Intl.message('备注', name: 'remarkLabel', desc: '', args: []);
  }

  /// `提交流水`
  String get submitMovement {
    return Intl.message('提交流水', name: 'submitMovement', desc: '', args: []);
  }

  /// `提交成功`
  String get submitSuccess {
    return Intl.message('提交成功', name: 'submitSuccess', desc: '', args: []);
  }

  /// `提交失败`
  String get submitFailed {
    return Intl.message('提交失败', name: 'submitFailed', desc: '', args: []);
  }

  /// `调拨`
  String get transferAction {
    return Intl.message('调拨', name: 'transferAction', desc: '', args: []);
  }

  /// `目的仓库`
  String get transferToWarehouse {
    return Intl.message(
      '目的仓库',
      name: 'transferToWarehouse',
      desc: '',
      args: [],
    );
  }

  /// `调拨成功`
  String get transferSuccess {
    return Intl.message('调拨成功', name: 'transferSuccess', desc: '', args: []);
  }

  /// `调拨失败`
  String get transferFailed {
    return Intl.message('调拨失败', name: 'transferFailed', desc: '', args: []);
  }

  /// `冲正`
  String get reverseAction {
    return Intl.message('冲正', name: 'reverseAction', desc: '', args: []);
  }

  /// `冲正原因`
  String get reverseReason {
    return Intl.message('冲正原因', name: 'reverseReason', desc: '', args: []);
  }

  /// `请填写冲正原因`
  String get reverseReasonRequired {
    return Intl.message(
      '请填写冲正原因',
      name: 'reverseReasonRequired',
      desc: '',
      args: [],
    );
  }

  /// `冲正成功`
  String get reverseSuccess {
    return Intl.message('冲正成功', name: 'reverseSuccess', desc: '', args: []);
  }

  /// `冲正失败`
  String get reverseFailed {
    return Intl.message('冲正失败', name: 'reverseFailed', desc: '', args: []);
  }

  /// `源仓库与目的仓库不能相同`
  String get sameWarehouse {
    return Intl.message(
      '源仓库与目的仓库不能相同',
      name: 'sameWarehouse',
      desc: '',
      args: [],
    );
  }

  /// `出库数量不能超过当前库存`
  String get negativeStock {
    return Intl.message(
      '出库数量不能超过当前库存',
      name: 'negativeStock',
      desc: '',
      args: [],
    );
  }

  /// `请先查询 SKU 库存`
  String get scanSkuFirst {
    return Intl.message(
      '请先查询 SKU 库存',
      name: 'scanSkuFirst',
      desc: '',
      args: [],
    );
  }

  /// `请先选择仓库`
  String get pickWarehouseFirst {
    return Intl.message(
      '请先选择仓库',
      name: 'pickWarehouseFirst',
      desc: '',
      args: [],
    );
  }

  /// `请输入正整数数量`
  String get quantityInvalid {
    return Intl.message(
      '请输入正整数数量',
      name: 'quantityInvalid',
      desc: '',
      args: [],
    );
  }

  /// `近期流水`
  String get recentMovements {
    return Intl.message('近期流水', name: 'recentMovements', desc: '', args: []);
  }

  /// `仓库数`
  String get metricWarehouses {
    return Intl.message('仓库数', name: 'metricWarehouses', desc: '', args: []);
  }

  /// `在库 SKU`
  String get metricSkus {
    return Intl.message('在库 SKU', name: 'metricSkus', desc: '', args: []);
  }

  /// `库存总量`
  String get metricTotalQuantity {
    return Intl.message(
      '库存总量',
      name: 'metricTotalQuantity',
      desc: '',
      args: [],
    );
  }

  /// `流水数`
  String get metricMovements {
    return Intl.message('流水数', name: 'metricMovements', desc: '', args: []);
  }

  /// `低库存清单`
  String get lowStockTitle {
    return Intl.message('低库存清单', name: 'lowStockTitle', desc: '', args: []);
  }

  /// `暂无低库存项`
  String get lowStockEmpty {
    return Intl.message('暂无低库存项', name: 'lowStockEmpty', desc: '', args: []);
  }

  /// `暂无审批请求`
  String get approvalEmpty {
    return Intl.message('暂无审批请求', name: 'approvalEmpty', desc: '', args: []);
  }

  /// `全部`
  String get approvalFilterAll {
    return Intl.message('全部', name: 'approvalFilterAll', desc: '', args: []);
  }

  /// `待审批`
  String get approvalStatusPending {
    return Intl.message(
      '待审批',
      name: 'approvalStatusPending',
      desc: '',
      args: [],
    );
  }

  /// `已通过`
  String get approvalStatusApproved {
    return Intl.message(
      '已通过',
      name: 'approvalStatusApproved',
      desc: '',
      args: [],
    );
  }

  /// `已驳回`
  String get approvalStatusRejected {
    return Intl.message(
      '已驳回',
      name: 'approvalStatusRejected',
      desc: '',
      args: [],
    );
  }

  /// `已撤销`
  String get approvalStatusCancelled {
    return Intl.message(
      '已撤销',
      name: 'approvalStatusCancelled',
      desc: '',
      args: [],
    );
  }

  /// `通过`
  String get approvalApprove {
    return Intl.message('通过', name: 'approvalApprove', desc: '', args: []);
  }

  /// `驳回`
  String get approvalReject {
    return Intl.message('驳回', name: 'approvalReject', desc: '', args: []);
  }

  /// `撤销`
  String get approvalCancel {
    return Intl.message('撤销', name: 'approvalCancel', desc: '', args: []);
  }

  /// `确定撤销该审批请求吗？`
  String get approvalCancelConfirm {
    return Intl.message(
      '确定撤销该审批请求吗？',
      name: 'approvalCancelConfirm',
      desc: '',
      args: [],
    );
  }

  /// `审批意见`
  String get approvalComment {
    return Intl.message('审批意见', name: 'approvalComment', desc: '', args: []);
  }

  /// `操作被拒绝：状态已变更或无权限`
  String get approvalActionRejected {
    return Intl.message(
      '操作被拒绝：状态已变更或无权限',
      name: 'approvalActionRejected',
      desc: '',
      args: [],
    );
  }

  /// `入库`
  String get pickingTypeIncoming {
    return Intl.message('入库', name: 'pickingTypeIncoming', desc: '', args: []);
  }

  /// `内部调拨`
  String get pickingTypeInternal {
    return Intl.message(
      '内部调拨',
      name: 'pickingTypeInternal',
      desc: '',
      args: [],
    );
  }

  /// `草稿`
  String get pickingStateDraft {
    return Intl.message('草稿', name: 'pickingStateDraft', desc: '', args: []);
  }

  /// `已确认`
  String get pickingStateConfirmed {
    return Intl.message(
      '已确认',
      name: 'pickingStateConfirmed',
      desc: '',
      args: [],
    );
  }

  /// `已完成`
  String get pickingStateDone {
    return Intl.message('已完成', name: 'pickingStateDone', desc: '', args: []);
  }

  /// `已取消`
  String get pickingStateCancelled {
    return Intl.message(
      '已取消',
      name: 'pickingStateCancelled',
      desc: '',
      args: [],
    );
  }

  /// `盘点`
  String get stocktakeAction {
    return Intl.message('盘点', name: 'stocktakeAction', desc: '', args: []);
  }

  /// `差异数量`
  String get stocktakeDiffLabel {
    return Intl.message('差异数量', name: 'stocktakeDiffLabel', desc: '', args: []);
  }

  /// `正数=盘盈，负数=盘亏`
  String get stocktakeDiffHint {
    return Intl.message(
      '正数=盘盈，负数=盘亏',
      name: 'stocktakeDiffHint',
      desc: '',
      args: [],
    );
  }

  /// `差异数量不能为 0`
  String get stocktakeZeroDiff {
    return Intl.message(
      '差异数量不能为 0',
      name: 'stocktakeZeroDiff',
      desc: '',
      args: [],
    );
  }

  /// `盘点已生效`
  String get stocktakeSuccess {
    return Intl.message('盘点已生效', name: 'stocktakeSuccess', desc: '', args: []);
  }

  /// `盘点失败`
  String get stocktakeFailed {
    return Intl.message('盘点失败', name: 'stocktakeFailed', desc: '', args: []);
  }

  /// `SKU`
  String get skuLabel {
    return Intl.message('SKU', name: 'skuLabel', desc: '', args: []);
  }

  /// `到货通知`
  String get navInbound {
    return Intl.message('到货通知', name: 'navInbound', desc: '', args: []);
  }

  /// `扫描/输入 ASN 单号`
  String get asnScanHint {
    return Intl.message(
      '扫描/输入 ASN 单号',
      name: 'asnScanHint',
      desc: '',
      args: [],
    );
  }

  /// `暂无到货通知单`
  String get asnEmpty {
    return Intl.message('暂无到货通知单', name: 'asnEmpty', desc: '', args: []);
  }

  /// `单号不存在，请检查后重试`
  String get asnNotFound {
    return Intl.message(
      '单号不存在，请检查后重试',
      name: 'asnNotFound',
      desc: '',
      args: [],
    );
  }

  /// `操作被拒绝：请核对数量、质检与单据状态`
  String get asnInvalidInput {
    return Intl.message(
      '操作被拒绝：请核对数量、质检与单据状态',
      name: 'asnInvalidInput',
      desc: '',
      args: [],
    );
  }

  /// `登录已过期，请重新登录`
  String get asnUnauthorized {
    return Intl.message(
      '登录已过期，请重新登录',
      name: 'asnUnauthorized',
      desc: '',
      args: [],
    );
  }

  /// `网络异常，请稍后重试`
  String get asnNetwork {
    return Intl.message('网络异常，请稍后重试', name: 'asnNetwork', desc: '', args: []);
  }

  /// `有 {count} 条离线作业待同步`
  String offlinePending(int count) {
    return Intl.message(
      '有 $count 条离线作业待同步',
      name: 'offlinePending',
      desc: '',
      args: [count],
    );
  }

  /// `重试`
  String get offlineRetryNow {
    return Intl.message('重试', name: 'offlineRetryNow', desc: '', args: []);
  }

  /// `网络不可用，已存入离线队列，恢复后自动补传`
  String get offlineQueued {
    return Intl.message(
      '网络不可用，已存入离线队列，恢复后自动补传',
      name: 'offlineQueued',
      desc: '',
      args: [],
    );
  }

  /// `操作失败，请稍后重试`
  String get asnUnknown {
    return Intl.message('操作失败，请稍后重试', name: 'asnUnknown', desc: '', args: []);
  }

  /// `草稿`
  String get asnStatusDraft {
    return Intl.message('草稿', name: 'asnStatusDraft', desc: '', args: []);
  }

  /// `已宣告`
  String get asnStatusAnnounced {
    return Intl.message('已宣告', name: 'asnStatusAnnounced', desc: '', args: []);
  }

  /// `收货中`
  String get asnStatusReceiving {
    return Intl.message('收货中', name: 'asnStatusReceiving', desc: '', args: []);
  }

  /// `已完结`
  String get asnStatusCompleted {
    return Intl.message('已完结', name: 'asnStatusCompleted', desc: '', args: []);
  }

  /// `已取消`
  String get asnStatusCancelled {
    return Intl.message('已取消', name: 'asnStatusCancelled', desc: '', args: []);
  }

  /// `仓库`
  String get asnWarehouse {
    return Intl.message('仓库', name: 'asnWarehouse', desc: '', args: []);
  }

  /// `发货方`
  String get asnPartner {
    return Intl.message('发货方', name: 'asnPartner', desc: '', args: []);
  }

  /// `预期`
  String get asnQtyExpected {
    return Intl.message('预期', name: 'asnQtyExpected', desc: '', args: []);
  }

  /// `已收`
  String get asnQtyReceived {
    return Intl.message('已收', name: 'asnQtyReceived', desc: '', args: []);
  }

  /// `已上架`
  String get asnQtyPutaway {
    return Intl.message('已上架', name: 'asnQtyPutaway', desc: '', args: []);
  }

  /// `质检通过`
  String get asnQcPass {
    return Intl.message('质检通过', name: 'asnQcPass', desc: '', args: []);
  }

  /// `待检`
  String get asnQcPending {
    return Intl.message('待检', name: 'asnQcPending', desc: '', args: []);
  }

  /// `未通过质检的行不在此列，需回收货环节改为通过后再上架`
  String get asnPutawayQcPendingHint {
    return Intl.message(
      '未通过质检的行不在此列，需回收货环节改为通过后再上架',
      name: 'asnPutawayQcPendingHint',
      desc: '',
      args: [],
    );
  }

  /// `质检不合格`
  String get asnQcFail {
    return Intl.message('质检不合格', name: 'asnQcFail', desc: '', args: []);
  }

  /// `批次号`
  String get asnLotName {
    return Intl.message('批次号', name: 'asnLotName', desc: '', args: []);
  }

  /// `收货`
  String get asnActionReceive {
    return Intl.message('收货', name: 'asnActionReceive', desc: '', args: []);
  }

  /// `更多操作`
  String get asnMoreActions {
    return Intl.message('更多操作', name: 'asnMoreActions', desc: '', args: []);
  }

  /// `宣告到货`
  String get asnActionAnnounce {
    return Intl.message('宣告到货', name: 'asnActionAnnounce', desc: '', args: []);
  }

  /// `完结`
  String get asnActionClose {
    return Intl.message('完结', name: 'asnActionClose', desc: '', args: []);
  }

  /// `取消单据`
  String get asnActionCancel {
    return Intl.message('取消单据', name: 'asnActionCancel', desc: '', args: []);
  }

  /// `确认对单据 {number} 执行「{action}」？`
  String asnActionConfirm(String action, String number) {
    return Intl.message(
      '确认对单据 $number 执行「$action」？',
      name: 'asnActionConfirm',
      desc: '',
      args: [action, number],
    );
  }

  /// `上架`
  String get asnActionPutaway {
    return Intl.message('上架', name: 'asnActionPutaway', desc: '', args: []);
  }

  /// `取消`
  String get asnCancel {
    return Intl.message('取消', name: 'asnCancel', desc: '', args: []);
  }

  /// `收货 {number}`
  String asnReceiveTitle(String number) {
    return Intl.message(
      '收货 $number',
      name: 'asnReceiveTitle',
      desc: '',
      args: [number],
    );
  }

  /// `本次收货`
  String get asnReceiveQty {
    return Intl.message('本次收货', name: 'asnReceiveQty', desc: '', args: []);
  }

  /// `剩余`
  String get asnReceiveRemaining {
    return Intl.message('剩余', name: 'asnReceiveRemaining', desc: '', args: []);
  }

  /// `请先填写收货数量`
  String get asnNothingToReceive {
    return Intl.message(
      '请先填写收货数量',
      name: 'asnNothingToReceive',
      desc: '',
      args: [],
    );
  }

  /// `已达本行上限`
  String get asnQtyAtLimit {
    return Intl.message(
      '已达本行上限',
      name: 'asnQtyAtLimit',
      desc: '',
      args: [],
    );
  }

  /// `扫到的 SKU 不在本单中`
  String get asnSkuNotInOrder {
    return Intl.message(
      '扫到的 SKU 不在本单中',
      name: 'asnSkuNotInOrder',
      desc: '',
      args: [],
    );
  }

  /// `扫码 +1`
  String get scanQtyAddOne {
    return Intl.message(
      '扫码 +1',
      name: 'scanQtyAddOne',
      desc: '',
      args: [],
    );
  }

  /// `收货数量不能超过剩余可收数`
  String get asnOverReceive {
    return Intl.message(
      '收货数量不能超过剩余可收数',
      name: 'asnOverReceive',
      desc: '',
      args: [],
    );
  }

  /// `收货成功，已生成入库拣货单`
  String get asnReceiveSuccess {
    return Intl.message(
      '收货成功，已生成入库拣货单',
      name: 'asnReceiveSuccess',
      desc: '',
      args: [],
    );
  }

  /// `上架 {number}`
  String asnPutawayTitle(String number) {
    return Intl.message(
      '上架 $number',
      name: 'asnPutawayTitle',
      desc: '',
      args: [number],
    );
  }

  /// `本次上架`
  String get asnPutawayQty {
    return Intl.message('本次上架', name: 'asnPutawayQty', desc: '', args: []);
  }

  /// `剩余`
  String get asnPutawayRemaining {
    return Intl.message('剩余', name: 'asnPutawayRemaining', desc: '', args: []);
  }

  /// `目标库位`
  String get asnPutawayTargetLocation {
    return Intl.message(
      '目标库位',
      name: 'asnPutawayTargetLocation',
      desc: '',
      args: [],
    );
  }

  /// `请先填写上架数量`
  String get asnNothingToPutaway {
    return Intl.message(
      '请先填写上架数量',
      name: 'asnNothingToPutaway',
      desc: '',
      args: [],
    );
  }

  /// `上架数量不能超过剩余可上架数`
  String get asnOverPutaway {
    return Intl.message(
      '上架数量不能超过剩余可上架数',
      name: 'asnOverPutaway',
      desc: '',
      args: [],
    );
  }

  /// `请为每行选择目标库位`
  String get asnLocationRequired {
    return Intl.message(
      '请为每行选择目标库位',
      name: 'asnLocationRequired',
      desc: '',
      args: [],
    );
  }

  /// `扫到的库位不在可选列表中`
  String get asnLocationNotFound {
    return Intl.message(
      '扫到的库位不在可选列表中',
      name: 'asnLocationNotFound',
      desc: '',
      args: [],
    );
  }

  /// `上架成功，已生成上架拣货单`
  String get asnPutawaySuccess {
    return Intl.message(
      '上架成功，已生成上架拣货单',
      name: 'asnPutawaySuccess',
      desc: '',
      args: [],
    );
  }

  /// `出库作业`
  String get navOutbound {
    return Intl.message('出库作业', name: 'navOutbound', desc: '', args: []);
  }

  /// `扫描/输入拣货单号`
  String get outboundScanHint {
    return Intl.message(
      '扫描/输入拣货单号',
      name: 'outboundScanHint',
      desc: '',
      args: [],
    );
  }

  /// `扫码`
  String get scanTitle {
    return Intl.message('扫码', name: 'scanTitle', desc: '', args: []);
  }

  /// `手电筒`
  String get scanTorch {
    return Intl.message('手电筒', name: 'scanTorch', desc: '', args: []);
  }

  /// `将条码对准取景框`
  String get scanHintCenter {
    return Intl.message(
      '将条码对准取景框',
      name: 'scanHintCenter',
      desc: '',
      args: [],
    );
  }

  /// `手动输入条码`
  String get scanManualHint {
    return Intl.message(
      '手动输入条码',
      name: 'scanManualHint',
      desc: '',
      args: [],
    );
  }

  /// `拣货单号不存在`
  String get outboundNotFound {
    return Intl.message(
      '拣货单号不存在',
      name: 'outboundNotFound',
      desc: '',
      args: [],
    );
  }

  /// `操作被拒绝：请核对库存与单据状态`
  String get outboundRejected {
    return Intl.message(
      '操作被拒绝：请核对库存与单据状态',
      name: 'outboundRejected',
      desc: '',
      args: [],
    );
  }

  /// `登录已过期，请重新登录`
  String get outboundUnauthorized {
    return Intl.message(
      '登录已过期，请重新登录',
      name: 'outboundUnauthorized',
      desc: '',
      args: [],
    );
  }

  /// `网络异常，请稍后重试`
  String get outboundNetwork {
    return Intl.message(
      '网络异常，请稍后重试',
      name: 'outboundNetwork',
      desc: '',
      args: [],
    );
  }

  /// `操作失败，请稍后重试`
  String get outboundUnknown {
    return Intl.message(
      '操作失败，请稍后重试',
      name: 'outboundUnknown',
      desc: '',
      args: [],
    );
  }

  /// `收货客户`
  String get outboundConsignee {
    return Intl.message('收货客户', name: 'outboundConsignee', desc: '', args: []);
  }

  /// `确认拣货`
  String get outboundConfirm {
    return Intl.message('确认拣货', name: 'outboundConfirm', desc: '', args: []);
  }

  /// `出库单列表`
  String get outboundList {
    return Intl.message('出库单列表', name: 'outboundList', desc: '', args: []);
  }

  /// `新建出库单`
  String get outboundCreate {
    return Intl.message('新建出库单', name: 'outboundCreate', desc: '', args: []);
  }

  /// `暂无出库单`
  String get outboundEmpty {
    return Intl.message('暂无出库单', name: 'outboundEmpty', desc: '', args: []);
  }

  /// `行`
  String get outboundLineCount {
    return Intl.message('行', name: 'outboundLineCount', desc: '', args: []);
  }

  /// `出库单已创建`
  String get outboundCreated {
    return Intl.message('出库单已创建', name: 'outboundCreated', desc: '', args: []);
  }

  /// `草稿`
  String get outboundStateDraft {
    return Intl.message('草稿', name: 'outboundStateDraft', desc: '', args: []);
  }

  /// `已确认`
  String get outboundStateConfirmed {
    return Intl.message('已确认', name: 'outboundStateConfirmed', desc: '', args: []);
  }

  /// `已完成`
  String get outboundStateDone {
    return Intl.message('已完成', name: 'outboundStateDone', desc: '', args: []);
  }

  /// `已取消`
  String get outboundStateCancelled {
    return Intl.message('已取消', name: 'outboundStateCancelled', desc: '', args: []);
  }

  /// `出库仓库`
  String get outboundPickWarehouse {
    return Intl.message('出库仓库', name: 'outboundPickWarehouse', desc: '', args: []);
  }

  /// `客户编码`
  String get outboundPartner {
    return Intl.message('客户编码', name: 'outboundPartner', desc: '', args: []);
  }

  /// `添加商品行`
  String get outboundAddLine {
    return Intl.message('添加商品行', name: 'outboundAddLine', desc: '', args: []);
  }

  /// `商品编码`
  String get outboundProduct {
    return Intl.message('商品编码', name: 'outboundProduct', desc: '', args: []);
  }

  /// `数量`
  String get outboundQuantity {
    return Intl.message('数量', name: 'outboundQuantity', desc: '', args: []);
  }

  /// `创建`
  String get outboundSubmitCreate {
    return Intl.message('创建', name: 'outboundSubmitCreate', desc: '', args: []);
  }

  /// `删除该行`
  String get outboundRemoveLine {
    return Intl.message('删除该行', name: 'outboundRemoveLine', desc: '', args: []);
  }

  /// `校验出库`
  String get outboundValidate {
    return Intl.message('校验出库', name: 'outboundValidate', desc: '', args: []);
  }

  /// `已确认，可开始拣货`
  String get outboundConfirmed {
    return Intl.message(
      '已确认，可开始拣货',
      name: 'outboundConfirmed',
      desc: '',
      args: [],
    );
  }

  /// `出库完成，库存已扣减`
  String get outboundValidated {
    return Intl.message(
      '出库完成，库存已扣减',
      name: 'outboundValidated',
      desc: '',
      args: [],
    );
  }

  /// `扫到的 SKU 不在本单中`
  String get outboundSkuNotInOrder {
    return Intl.message(
      '扫到的 SKU 不在本单中',
      name: 'outboundSkuNotInOrder',
      desc: '',
      args: [],
    );
  }

  /// `请先扫码核对一行`
  String get outboundSelectLineFirst {
    return Intl.message(
      '请先扫码核对一行',
      name: 'outboundSelectLineFirst',
      desc: '',
      args: [],
    );
  }

  /// `批次已登记`
  String get outboundLotAdded {
    return Intl.message('批次已登记', name: 'outboundLotAdded', desc: '', args: []);
  }

  /// `该批次已登记过`
  String get outboundLotDuplicated {
    return Intl.message(
      '该批次已登记过',
      name: 'outboundLotDuplicated',
      desc: '',
      args: [],
    );
  }

  /// `还有未核对的行`
  String get outboundUnverifiedLines {
    return Intl.message(
      '还有未核对的行',
      name: 'outboundUnverifiedLines',
      desc: '',
      args: [],
    );
  }

  /// `已核对 `
  String get outboundVerifiedPrefix {
    return Intl.message(
      '已核对 ',
      name: 'outboundVerifiedPrefix',
      desc: '',
      args: [],
    );
  }

  /// `批次 `
  String get outboundLotPrefix {
    return Intl.message('批次 ', name: 'outboundLotPrefix', desc: '', args: []);
  }

  /// `批次号`
  String get outboundLotHint {
    return Intl.message('批次号', name: 'outboundLotHint', desc: '', args: []);
  }

  /// `登记`
  String get outboundRegister {
    return Intl.message('登记', name: 'outboundRegister', desc: '', args: []);
  }

  /// `仍有行未扫码核对，确定继续校验扣减？`
  String get outboundUnverifiedBody {
    return Intl.message(
      '仍有行未扫码核对，确定继续校验扣减？',
      name: 'outboundUnverifiedBody',
      desc: '',
      args: [],
    );
  }

  /// `我的`
  String get profileTitle {
    return Intl.message('我的', name: 'profileTitle', desc: '', args: []);
  }

  /// `加载失败`
  String get profileLoadFailed {
    return Intl.message('加载失败', name: 'profileLoadFailed', desc: '', args: []);
  }

  /// `退出登录`
  String get profileLogout {
    return Intl.message('退出登录', name: 'profileLogout', desc: '', args: []);
  }

  /// `租户`
  String get profileTenant {
    return Intl.message('租户', name: 'profileTenant', desc: '', args: []);
  }

  /// `真实姓名`
  String get profileRealname {
    return Intl.message('真实姓名', name: 'profileRealname', desc: '', args: []);
  }

  /// `昵称`
  String get profileNickname {
    return Intl.message('昵称', name: 'profileNickname', desc: '', args: []);
  }

  /// `性别`
  String get profileGender {
    return Intl.message('性别', name: 'profileGender', desc: '', args: []);
  }

  /// `男`
  String get profileGenderMale {
    return Intl.message('男', name: 'profileGenderMale', desc: '', args: []);
  }

  /// `女`
  String get profileGenderFemale {
    return Intl.message('女', name: 'profileGenderFemale', desc: '', args: []);
  }

  /// `保密`
  String get profileGenderSecret {
    return Intl.message('保密', name: 'profileGenderSecret', desc: '', args: []);
  }

  /// `手机号`
  String get profileContactPhone {
    return Intl.message('手机号', name: 'profileContactPhone', desc: '', args: []);
  }

  /// `邮箱`
  String get profileContactEmail {
    return Intl.message('邮箱', name: 'profileContactEmail', desc: '', args: []);
  }

  /// `绑定手机号`
  String get profileBindPhone {
    return Intl.message('绑定手机号', name: 'profileBindPhone', desc: '', args: []);
  }

  /// `绑定邮箱`
  String get profileBindEmail {
    return Intl.message('绑定邮箱', name: 'profileBindEmail', desc: '', args: []);
  }

  /// `部门`
  String get profileOrg {
    return Intl.message('部门', name: 'profileOrg', desc: '', args: []);
  }

  /// `岗位`
  String get profilePosition {
    return Intl.message('岗位', name: 'profilePosition', desc: '', args: []);
  }

  /// `角色`
  String get profileRoles {
    return Intl.message('角色', name: 'profileRoles', desc: '', args: []);
  }

  /// `上次登录`
  String get profileLastLogin {
    return Intl.message('上次登录', name: 'profileLastLogin', desc: '', args: []);
  }

  /// `修改密码`
  String get profileChangePassword {
    return Intl.message('修改密码', name: 'profileChangePassword', desc: '', args: []);
  }

  /// `原密码`
  String get profileOldPassword {
    return Intl.message('原密码', name: 'profileOldPassword', desc: '', args: []);
  }

  /// `新密码`
  String get profileNewPassword {
    return Intl.message('新密码', name: 'profileNewPassword', desc: '', args: []);
  }

  /// `确认新密码`
  String get profileConfirmPassword {
    return Intl.message('确认新密码', name: 'profileConfirmPassword', desc: '', args: []);
  }

  /// `两次输入的新密码不一致`
  String get profilePasswordMismatch {
    return Intl.message('两次输入的新密码不一致', name: 'profilePasswordMismatch', desc: '', args: []);
  }

  /// `密码已修改`
  String get profilePasswordChanged {
    return Intl.message('密码已修改', name: 'profilePasswordChanged', desc: '', args: []);
  }

  /// `验证码`
  String get profileVerificationCode {
    return Intl.message('验证码', name: 'profileVerificationCode', desc: '', args: []);
  }

  /// `发送验证码`
  String get profileSendCode {
    return Intl.message('发送验证码', name: 'profileSendCode', desc: '', args: []);
  }

  /// `验证码已发送`
  String get profileCodeSent {
    return Intl.message('验证码已发送', name: 'profileCodeSent', desc: '', args: []);
  }

  /// `拍照`
  String get profileCamera {
    return Intl.message('拍照', name: 'profileCamera', desc: '', args: []);
  }

  /// `从相册选择`
  String get profileGallery {
    return Intl.message('从相册选择', name: 'profileGallery', desc: '', args: []);
  }

  /// `删除头像`
  String get profileDeleteAvatar {
    return Intl.message('删除头像', name: 'profileDeleteAvatar', desc: '', args: []);
  }

  /// `已绑定`
  String get profileContactBound {
    return Intl.message('已绑定', name: 'profileContactBound', desc: '', args: []);
  }

  /// `未绑定`
  String get profileUnbound {
    return Intl.message('未绑定', name: 'profileUnbound', desc: '', args: []);
  }

  /// `保存`
  String get profileSave {
    return Intl.message('保存', name: 'profileSave', desc: '', args: []);
  }

  /// `已保存`
  String get profileSaved {
    return Intl.message('已保存', name: 'profileSaved', desc: '', args: []);
  }

  /// `更新失败`
  String get profileUpdateFailed {
    return Intl.message('更新失败', name: 'profileUpdateFailed', desc: '', args: []);
  }

  /// `输入有误`
  String get profileInvalidInput {
    return Intl.message('输入有误', name: 'profileInvalidInput', desc: '', args: []);
  }

  /// `网络异常`
  String get profileNetwork {
    return Intl.message('网络异常', name: 'profileNetwork', desc: '', args: []);
  }

  /// `登录已过期，请重新登录`
  String get profileUnauthorized {
    return Intl.message('登录已过期，请重新登录', name: 'profileUnauthorized', desc: '', args: []);
  }

  /// `确定要退出登录吗？`
  String get profileLogoutConfirm {
    return Intl.message('确定要退出登录吗？', name: 'profileLogoutConfirm', desc: '', args: []);
  }

  /// `效期（YYYY-MM-DD）`
  String get asnExpiryDate {
    return Intl.message(
      '效期（YYYY-MM-DD）',
      name: 'asnExpiryDate',
      desc: '',
      args: [],
    );
  }

  /// `效期格式错误，应为 YYYY-MM-DD`
  String get asnExpiryInvalid {
    return Intl.message(
      '效期格式错误，应为 YYYY-MM-DD',
      name: 'asnExpiryInvalid',
      desc: '',
      args: [],
    );
  }
}

class AppLocalizationDelegate extends LocalizationsDelegate<S> {
  const AppLocalizationDelegate();

  List<Locale> get supportedLocales {
    return const <Locale>[
      Locale.fromSubtags(languageCode: 'zh', countryCode: 'CN'),
      Locale.fromSubtags(languageCode: 'en', countryCode: 'US'),
    ];
  }

  @override
  bool isSupported(Locale locale) => _isSupported(locale);
  @override
  Future<S> load(Locale locale) => S.load(locale);
  @override
  bool shouldReload(AppLocalizationDelegate old) => false;

  bool _isSupported(Locale locale) {
    for (var supportedLocale in supportedLocales) {
      if (supportedLocale.languageCode == locale.languageCode) {
        return true;
      }
    }
    return false;
  }
}
