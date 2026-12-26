# 更新日志

本项目遵循 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/) 规范，
版本号遵循 [语义化版本](https://semver.org/lang/zh-CN/)。

> 本文件自 2026-12-26 起开始记录，只记录对使用者有影响的功能性变更；
> 已发布版本的内容取自各版本的发布说明；更早的未发版提交不逐条回溯。

## [Unreleased]

（暂无）

## [1.0.0] - 2026-12-21

> 发布说明原文：[GitHub Release v1.0.0](https://github.com/tx7do/go-wind-wms/releases/tag/v1.0.0)

GoWind WMS 首个正式版。从 GoWind ERP 基座衍生，本版本完整交付**入库、出库、库存运营**三大链路，管理端（Vue3 admin）与移动端（Flutter PDA）端到端打通。

### ✨ 功能

#### 入库链（M1）
- 到货通知单（ASN）：预约 / 收货 / 上架，后端端到端
- admin 管理页 + Flutter PDA 收货 / 上架

#### 出库链（M2）
- OUTGOING 出库直发链：拣货单直接创建，FEFO 扣减端到端
- 波次合并执行 + FEFO 批次链闭环 + PDA 出库扫码

#### 库存运营（M3）
- 批次效期闭环：ASN 收货录效期，FEFO 按真实效期先扣
- 库存冻结 + 库龄报表

#### PDA / 移动端
- PDA 扫码全链路接通 + 离线 outbox 闭环（断网可作业，恢复自动补传）
- 出库单新建；修复手机 web 软键盘弹起即收等输入体验问题

### 🔧 工程与安全

- **ID 类型定版**：全链从 uint32 收敛到有符号 int64（breaking 已在本版内收敛完毕）
- 未认证上传内存耗尽防护：中间件处理前先限制请求体大小
- 同步基座安全批次；补齐 app 网关 ASN 三态与出库新建
- 端口全景规划，避让同家族项目（MES / CMS / OA 等）
- 多语言 README（English / 日本語）

### 技术栈

Go 1.26+ / Kratos 2.9 · Vue 3 · Flutter 3

**Full Changelog**: https://github.com/tx7do/go-wind-wms/commits/v1.0.0
