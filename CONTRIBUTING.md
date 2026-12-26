# 贡献指南

感谢关注 GoWind WMS！提交 PR 前请花两分钟读完本页。

## 行为准则

参与本项目即代表你同意遵守[行为准则](./.github/CODE_OF_CONDUCT.md)。请在讨论、Issue 与 PR 中保持友善与专业。

## 开发环境

环境要求以 [README「快速开始」](./README.md#快速开始) 为准（Go 版本以 `backend/go.mod` 为准）。日常开发最常用的命令：

```bash
cd backend && ./scripts/docker/libs_only.sh   # 启动 PostgreSQL / Redis 等依赖；Windows 用 .\scripts\docker\libs_only.ps1
gow run core     # 以下三条仍在 backend/ 下执行。core 是核心业务服务，也是唯一连数据库的服务，必须启动
gow run admin    # 管理后台 BFF（REST :6900）
gow run app      # 移动端 BFF（REST :6700，PDA 使用）
cd frontend/admin && pnpm install && pnpm dev  # 管理后台（单仓多包，只能用 pnpm）
cd frontend/app/flutter_app && flutter pub get && flutter run   # PDA / 移动端
```

> admin / app 不直接连数据库，经 etcd 发现 core 并转发业务请求——只起 BFF 不起 core 时业务接口全部不可用。

## 提交前自检

1. **先读仓内的开发指南**，它们是评审依据：后端见 [backend/AGENTS.md](./backend/AGENTS.md)（三服务架构、分层规约、错误处理、「新增业务模块 Checklist」），管理后台见 [frontend/admin/AGENTS.md](./frontend/admin/AGENTS.md)（Vben 框架核心机制、「新建业务模块 Checklist」），PDA 见 [frontend/app/flutter_app/AGENTS.md](./frontend/app/flutter_app/AGENTS.md)。
2. **不要手改生成产物**。改了 `.proto` 或 ent schema 后重新生成，并连同产物一并提交：

   ```bash
   cd backend
   make api        # proto → Go
   make openapi    # OpenAPI 文档
   make ts         # OpenAPI → 前端 TypeScript 客户端
   make ent        # ent schema → ORM
   ```

3. **本地验证**。本仓目前没有 CI，合并前以你的本地结果为准：

   ```bash
   cd backend && go vet ./... && make test && make lint              # 后端（lint 需已安装 golangci-lint）
   cd frontend/admin && pnpm check:type && pnpm lint                 # 管理后台
   ```

4. **多租户与库存一致性**：业务数据的读写必须带租户过滤；出入库流水的状态机与服务端校验、跨仓调拨的单事务原子执行是「库存账实一致」的基础，改动这条链路必须带回归测试；不引入硬编码的密钥 / 凭据，catch 到的错误不要静默吞掉。
5. **文档**：README 是三语（`README.md` / `README.en-US.md` / `README.ja-JP.md`），改了功能或命令请三份同步；对使用者可见的变更在 [CHANGELOG.md](./CHANGELOG.md) 的 Unreleased 下加一条。

## 提交规范

采用 [Conventional Commits](https://www.conventionalcommits.org/zh-hans/)：`<type>(<scope>): <subject>`，常用 type 有 `feat` / `fix` / `docs` / `refactor` / `perf` / `test` / `build` / `ci` / `chore`；`scope` 可选，对应受影响的模块或服务（如 `feat(admin): ...`）。标题中英文均可，结尾不加句号。

## 提交 Pull Request

1. 基于最新的 `main` 创建特性分支（如 `feat/your-feature`），不要直接在 `main` 上开发
2. 标题遵循提交规范；描述里写清动机、改动内容与自测方式
3. 涉及数据库迁移、配置项或接口契约变更的，在描述里单独列出
4. 一个 PR 只解决一个问题，便于评审与回退

## 报告问题

提 Issue 请附：版本（tag 或 commit hash）、环境（操作系统、Go / Node / pnpm 版本）、最小复现步骤、期望与实际行为。**安全漏洞请按 [SECURITY.md](./SECURITY.md) 私下上报，勿开公开 Issue。**
