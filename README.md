<div align="center">

<img src="docs/brand/vortex-tile.svg" width="120" alt="GoWind WMS" />

# GoWind WMS

**Out-of-the-box WMS for small 3PL & e-commerce warehouses: bin-level stock, state-machine movements, atomic transfers & FEFO lots — live in half a day**

[![License](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE) [![codecov](https://codecov.io/gh/tx7do/go-wind-wms/graph/badge.svg)](https://codecov.io/gh/tx7do/go-wind-wms)

[![Go Version](https://img.shields.io/badge/Go-1.26+-00ADD8?logo=go&logoColor=white)](https://go.dev/) [![Vue](https://img.shields.io/badge/Vue-3.x-4FC08D?logo=vue.js&logoColor=white)](https://vuejs.org/) [![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev/) [![Kratos](https://img.shields.io/badge/Kratos-2.9-00ADD8?logo=go&logoColor=white)](https://go-kratos.dev/) [![Last Commit](https://img.shields.io/github/last-commit/tx7do/go-wind-wms?style=flat-square)](https://github.com/tx7do/go-wind-wms/commits/main) [![PRs Welcome](https://img.shields.io/badge/PRs-Welcome-brightgreen?style=flat-square)](https://makeapullrequest.com)

**English** | [中文](./README.zh-CN.md) | [日本語](./README.ja-JP.md)

</div>

---

Warehouses, stock, and floor operations — the core of small 3PL, e-commerce, and factory-finished-goods warehouses — run as one system: bin-level management, inbound/outbound movements (state machine + server-verified write-back), cross-warehouse transfers (single-transaction atomic), and FEFO lot/expiry control. Data is entered once and flows everywhere. No implementation consultants, no months-long rollout.

**GoWind WMS in three sentences:**

- **No implementation consultants** — Sign up and go: tenant, departments, roles, and admin are initialized automatically; permissions, approvals, internal messaging, and audit are all built in
- **Up and running in half a day** — Admin console plus mobile PDA out of the box; the core flows — transfer, stock verification — work from day one, with barcode scanning on the floor and a stock dashboard for management
- **Books always match the floor** — Odoo-style stock.quant/picking/move modeling: every stock change leaves a move-line execution record; quantity and cost are written back inside one transaction, fully traceable

Developers are well served too: API-first (RESTful / gRPC dual protocol with auto-generated OpenAPI docs), microservices, and native i18n — see the [Tech Stack](#tech-stack) below.

## Project Status

GoWind WMS is derived from the inventory module and common foundation of GoWind ERP (the same proven multi-tenant / permission / audit / approval-rail skeleton). **The open-source feature set is complete and verified by end-to-end smoke tests**:

- ✅ **M1 Inbound** — ASN booking → announce → receiving (over-receipt blocked) → putaway, with PDA barcode scanning
- ✅ **M2 Outbound** — direct outbound orders → confirm → validate (FEFO lot deduction) → wave execution (single failure never blocks)
- ✅ **M3 Inventory Operations** — lot expiry management (FEFO by real expiry), stock freeze (outbound blocked), aging report (30/60/90/180+ buckets)
- ✅ Common foundation — multi-tenancy, org & permissions, approval rail, audit, SaaS subscription quota, zh/en/ja i18n, dual-protocol API (RESTful / gRPC)

Key consistency logic (over-receipt / oversell guards, transfer atomicity, lot ledger integrity) is covered by regression tests and end-to-end smoke runs.

## Screenshots

| | |
|:---:|:---:|
| ![Stock dashboard](docs/screenshots/dashboard.png) | ![Warehouse management](docs/screenshots/warehouses.png) |
| *Stock dashboard* | *Warehouse management* |
| ![ASN (receive / putaway / close)](docs/screenshots/asn.png) | ![Pickings (transfer / outbound)](docs/screenshots/pickings.png) |
| *ASN (receive / putaway / close)* | *Pickings (transfer / outbound)* |
| ![Stock quants & freeze](docs/screenshots/inventory.png) | ![Wave execution](docs/screenshots/waves.png) |
| *Stock quants & freeze* | *Wave execution* |

## Open Source vs Commercial

GoWind WMS follows an open-core model: the open-source edition (MIT) covers the core warehouse operations loop — free for commercial use, customization, and self-hosting. The commercial edition (proprietary license) targets 3PL multi-owner and cross-border scenarios, shipped with deployment, training, and maintenance services. Both editions share the same foundation (the same multi-tenant base and inventory modeling), so upgrading is smooth.

| Capability | Open Source | Commercial |
|:--|:--:|:--|
| Inbound (ASN booking → over-receipt-guarded receiving → QC gate → putaway), outbound (direct orders, waves, FEFO lot deduction) | ✅ | ✅ |
| Stock engine (quant / move / lot, freeze, cross-warehouse transfer, aging report, dashboard) | ✅ | ✅ |
| Multi-tenant base (org & permissions, approval rail, full-chain audit, messaging, EN/ZH/JA) | ✅ | ✅ |
| Subscription & quota (plan catalog / tenant subscription / order & user quota guards) | ✅ | ✅ |
| **Multi-owner isolation** (owner-level stock & cost isolation, owner-dedicated bins) | — | ✅ |
| **Billing engine & wallet** (multi-basis auto invoicing, reconciliation, top-up & deduction, insufficient-balance outbound guard) | — | ✅ |
| **Cross-border & customs** (declaration lifecycle, trade documents, container receiving, FNSKU / relabel, per-container receiving & per-carton split shipping) | — | ✅ |
| **Reverse logistics & VAS** (RMA closed loop, value-added service orders & batch labeling) | — | ✅ |
| **Serial numbers** full-lifecycle tracking, cycle-count workstation | — | ✅ |
| **Open ecosystem** (OpenAPI keys, webhooks, data import/export jobs, carrier connectors, print template designer) | — | ✅ |
| **Reporting & BI** (self-serve dashboards, report subscriptions, ops metrics), monitoring & alerts | — | ✅ |
| **Enterprise governance** (MFA, OAuth2 + PKCE, online sessions, runtime config center) | — | ✅ |
| **Freight & transport** (shipments, shipping rates, loading & handover) | — | ✅ |
| Implementation & support | Community | Deployment / data migration / training / maintenance (annual) |

**How to choose:**

- **Open source**: single / few self-operated warehouses where books-matching-floor matters most; teams with developers who want deep customization; start with the core loop and evolve as the business grows.
- **Commercial**: 3PL warehouses that must auto-invoice owners by billing rules; cross-border warehouses with customs, freight-in, and FNSKU relabeling; integration with carriers / marketplaces / ERP; delivery and maintenance guarantees.

**Upgrade path**: the open edition keeps the `billing_event` hook interface and shares the same foundation and inventory modeling with the commercial edition — upgrade smoothly as the business grows, with historical data migrated. No rewrite.

**Try the commercial edition**: portal & online demo at [wms.gowind.cloud](https://wms.gowind.cloud/) — request a demo account via the contact below.

## Core Features

### Organization & Permissions

| Feature | Description |
|:---|:---|
| Multi-tenant Management | Tenant creation, enable/disable & data isolation; auto-init departments, roles & admin |
| User Management | Full lifecycle management, multi-role/dept/position binding |
| Role Management | Role & role group management with menu, API & data permissions |
| Permission Management | Permission groups, menu nodes & permission points, policy-engine-driven authorization, button-level control |
| Menu Management | Visual menu config with directory/page/button levels, dynamic rendering by permission |
| Department & Position Management | Multi-level department trees and position hierarchies with user binding |
| Authentication & Login Policy | JWT issuance & validation, login policy config, credential & token cache management |

### System & Operations

| Feature | Description |
|:---|:---|
| Audit Logs | Full-link audit of login, operation, API call, data access, permission change & policy evaluation — operator, IP, params & results |
| File Management | Unified upload/download to local or object storage, preview & grouping |
| Dictionary Management | Data dictionary categories & items with linked multilingual translation |
| Internal Messaging | Multi-level message categories, targeted delivery & read-status tracking, personal inbox |
| Task Scheduling | Cron job management, start/pause/execute, execution history & logs |
| Multi-language Management | Language management, unified translation for content, menus & UI text |

### WMS Business Modules

| Module | Description |
|:---|:---|
| ASN (Inbound) | Booking → announce → batch receiving (over-receipt blocked by row-level conditional updates) → QC gate → putaway grouped by target location, PDA barcode scanning |
| Stock Engine | quant (location×product unique) + move (state machine) + move-line (execution record) + lot (batch/expiry), moving-average cost, dual-track virtual locations |
| Direct Outbound | Outbound orders created directly (consignee + lines), confirm → validate in a single transaction, atomic negative-stock-guarded deduction |
| FEFO Lot Deduction | Unassigned outbound picks auto-split lots by expiry ascending; 409 on shortage; expiry recorded at receiving |
| Wave Execution | Multiple confirmed outbound pickings executed as one wave (single failure never blocks, retryable, auto-completion) |
| Stock Freeze | Frozen quants cannot be deducted by outbound (transfers unaffected), one-click freeze/unfreeze |
| Cross-Warehouse Transfer | INTERNAL picking with explicit source/target warehouses (both required), executed atomically in a single transaction |
| Aging Report | On-hand quantity bucketed by last inbound time (30/60/90/180+ days), filterable by warehouse |
| Executive Dashboard | Warehouse count / SKU count / total stock / movement count / low-stock list / 30-day trend |
| Subscription & Quota | Plan catalog + tenant subscription + read-only on expiry + monthly order/user quota guard |
| Approval Rail (generic) | Generic approval skeleton (multi-level flows, self-approval blocked, in-app notification on resolution) |
| Mobile business features | PDA scanning: receive/putaway, outbound confirm/validate, internal transfer, approval center, executive dashboard |


## Tech Stack

### Backend

| Layer | Technology | Description |
|:---|:---|:---|
| Language | [Go 1.26+](https://go.dev/) | High-performance compiled language |
| Framework | [go-kratos](https://go-kratos.dev/) | Microservice framework |
| DI | Hand-written assembly (`wiring.go`) | No DI framework; `make register` assists module registration |
| ORM | [Ent](https://entgo.io/) | Go entity framework |
| Database | [PostgreSQL](https://www.postgresql.org/) | Relational database |
| Cache | [Redis](https://redis.io/) | In-memory data store |
| Object Storage | [MinIO](https://min.io/) | S3-compatible object storage |
| Service Registry | [Etcd](https://etcd.io/) | Service discovery & configuration |
| Tracing | [Jaeger](https://www.jaegertracing.io/) + [OpenTelemetry](https://opentelemetry.io/) | Distributed observability |
| API Definition | [Protobuf](https://protobuf.dev/) + [buf.build](https://buf.build/) | Contract-first API design |

### Admin Frontend

| Technology | Description |
|:---|:---|
| [Vue 3](https://vuejs.org/) | Progressive frontend framework |
| [TypeScript](https://www.typescriptlang.org/) | Type-safe development |
| [Ant Design Vue](https://antdv.com/) | Enterprise UI component library |
| [Vben Admin](https://doc.vben.pro/) | Admin management framework |

### Mobile Frontend

| Version | Tech Stack | Use Case |
|:---|:---|:---|
| Flutter | [Flutter](https://flutter.dev/) + [BLoC](https://bloclibrary.dev/) | Cross-platform native app |

## Project Structure

```
go-wind-wms/
├── backend/                        # Backend services
│   ├── api/                        # Protobuf API definitions & generated code
│   │   ├── protos/                 # .proto source files
│   │   └── gen/                    # Generated code (Go / Dart / OpenAPI)
│   ├── app/
│   │   ├── admin/service/          # Admin BFF (HTTP/gRPC)
│   │   ├── app/service/            # Mobile BFF (HTTP/gRPC)
│   │   └── core/service/           # Core service (business logic + data layer)
│   ├── pkg/                        # Shared packages (auth/crypto/eventbus/JWT/middleware/OSS...)
│   └── scripts/                    # Deploy scripts (Docker/env setup)
├── frontend/
│   ├── admin/                      # Admin frontend (Vue3 + Ant Design Vue + Vben Admin)
│   └── app/
│       └── flutter_app/            # Mobile app (Flutter cross-platform native)
└── LICENSE
```

## Quick Start

### Prerequisites

- Go 1.26+
- Docker & Docker Compose
- Node.js 22 LTS & pnpm
- Flutter SDK
- buf (Protobuf toolchain)

### 1. Start Dependencies

```bash
cd backend

# Windows
.\scripts\docker\libs_only.ps1

# Linux / macOS
./scripts/docker/libs_only.sh
```

### 2. Start Backend

```bash
# Recommended: use gow CLI (installed by scripts/env/install_unix_dev.sh)
gow run admin   # Admin BFF (REST :6900)
gow run core    # Core business service (the only service that connects to the database, required)
gow run app     # Mobile BFF (REST :6700, used by the PDA app)
```

> admin/app do not connect to the database directly — they discover core-service via etcd and forward business requests. With only the BFFs running, all business APIs are unavailable. For production deployment & operations (PM2 / HTTPS / backup / security checklist), see the [Deployment Guide](./docs/deployment.md).

### 3. Start Frontend

```bash
# Admin panel
cd frontend/admin
pnpm install
pnpm dev

# Mobile app (Flutter)
cd frontend/app/flutter_app
flutter pub get
flutter run
```

### Common Commands

```bash
cd backend

# Generate Protobuf API code
make api

# Generate OpenAPI docs
make openapi

# Generate all code (ent + api + openapi)
make gen

# Build all services
make build

# Run tests
make test
```

> For more development workflows, see [Backend Docs](./backend/README.md) and [Scripts Guide](./backend/scripts/WORKFLOWS_AND_BEST_PRACTICES.md).

## Contact

- WeChat: `yang_lin_bo`
  - Open-source usage / customization: note `go-wind-wms`
  - Commercial edition / private deployment / implementation: note `商业版` (commercial)

## Contributing

We welcome all forms of contribution, including but not limited to:

- Submit [Issues](../../issues) to report bugs or suggest features
- Submit [Pull Requests](../../pulls) to fix issues or add features
- Improve documentation and translations
- Share your experience

## License

This project is licensed under the [MIT License](./LICENSE).

## Acknowledgements

[![JetBrains](https://resources.jetbrains.com/storage/products/company/brand/logos/jb_beam.svg)](https://jb.gg/OpenSource)

Thanks to [JetBrains](https://jb.gg/OpenSource) for providing free GoLand & WebStorm open source licenses.
