<div align="center">

<img src="docs/brand/vortex-tile.svg" width="120" alt="GoWind WMS" />

# GoWind WMS

**小規模 3PL・EC 倉庫向けのすぐに使える WMS：ロケーション単位の在庫、ステートマシン出入庫、アトミック移庫と FEFO ロット——半日で稼働**

[![License](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE) [![codecov](https://codecov.io/gh/tx7do/go-wind-wms/graph/badge.svg)](https://codecov.io/gh/tx7do/go-wind-wms)

[![Go Version](https://img.shields.io/badge/Go-1.26+-00ADD8?logo=go&logoColor=white)](https://go.dev/) [![Vue](https://img.shields.io/badge/Vue-3.x-4FC08D?logo=vue.js&logoColor=white)](https://vuejs.org/) [![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev/) [![Kratos](https://img.shields.io/badge/Kratos-2.9-00ADD8?logo=go&logoColor=white)](https://go-kratos.dev/) [![Last Commit](https://img.shields.io/github/last-commit/tx7do/go-wind-wms?style=flat-square)](https://github.com/tx7do/go-wind-wms/commits/main) [![PRs Welcome](https://img.shields.io/badge/PRs-Welcome-brightgreen?style=flat-square)](https://makeapullrequest.com)

[English](./README.md) | [中文](./README.zh-CN.md) | **日本語**

</div>

---

倉庫・在庫・現場作業——小規模 3PL・EC・工場完成品倉庫の核心を、ひとつのシステムで閉じます。ロケーション単位の管理、入出庫移動（状態機械 + サーバー検証の書き戻し）、倉庫間転送（単一トランザクションで原子的実行）、FEFO ロット/有効期限管理。データは一度入力すれば全体に行き渡ります。導入コンサルタントも、長い導入期間も不要です。

**GoWind WMS を 3 文で：**

- **導入コンサルタント不要** — 登録すればすぐ開始：テナント・部門・ロール・管理者は自動初期化、権限・承認・サイト内メッセージ・監査などの基盤機能をすべて内蔵
- **半日で使い始められる** — 管理コンソールとモバイル PDA を同梱。転送・在庫照合のコアフローがそのまま動き、倉庫の現場はバーコードスキャンで、経営層は在庫ダッシュボードで
- **帳簿と現場は常に一致** — Odoo 流の stock.quant/picking/move モデリング：すべての在庫変動には move-line の実行記録が残り、数量とコストは同一トランザクション内で書き戻され、完全に追跡可能

開発者にも扱いやすい設計：API ファースト（RESTful / gRPC デュアルプロトコル、OpenAPI ドキュメント自動生成）、マイクロサービス、ネイティブ多言語対応——詳しくは下記の[テクノロジースタック](#テクノロジースタック)を参照してください。

## プロジェクトの状況

GoWind WMS は GoWind ERP の在庫モジュールと汎用基盤から派生しました（実績のあるマルチテナント / 権限 / 監査 / 承認レールのスケルトンを継承）。**オープンソース版の機能は完成し、E2E スモークテストで検証済みです**：

- ✅ **M1 入庫** — ASN 予約 → 告知 → 受入（過剰受入ブロック）→ 棚入、PDA バーコード作業
- ✅ **M2 出庫** — 出庫直発 → 確認 → 検証（FEFO ロット控除）→ ウェーブ実行（単一失敗は非ブロック）
- ✅ **M3 在庫運用** — ロット有効期限管理（実効期による FEFO）、在庫凍結（出庫ブロック）、エイジングレポート（30/60/90/180+ 日）
- ✅ 汎用基盤 — マルチテナント、組織権限、承認レール、監査、SaaS サブスクリプション割当、中日英 i18n、デュアルプロトコル API

主要な整合性ロジック（過剰受入/過剰出荷ガード、転送の原子性、ロット台帳整合性）は回帰テストと E2E スモークでカバーされています。

## スクリーンショット

| | |
|:---:|:---:|
| ![在庫ダッシュボード](docs/screenshots/dashboard.png) | ![倉庫管理](docs/screenshots/warehouses.png) |
| *在庫ダッシュボード* | *倉庫管理* |
| ![入荷予定](docs/screenshots/asn.png) | ![ピッキング](docs/screenshots/pickings.png) |
| *入荷予定（受入/棚入/完了）* | *ピッキング（転送/出庫）* |
| ![在庫量と凍結](docs/screenshots/inventory.png) | ![ウェーブ実行](docs/screenshots/waves.png) |
| *在庫量と凍結* | *ウェーブ実行* |

## オープンソース版と商用版

GoWind WMS はオープンコアモデルを採用しています：オープンソース版（MIT）は倉庫コア作業ループをカバーし、商用利用・改変・自社ホスティングが自由です。商用版（プロプライエタリライセンス）は 3PL オーナー別・越境シナリオ向けに、導入・トレーニング・保守サービスを伴って提供します。両版は同一の基盤（マルチテナント基盤と在庫モデリング）を共有し、スムーズにアップグレードできます。

| 機能 | オープンソース版 | 商用版 |
|:--|:--:|:--|
| 入庫（ASN 予約 → 過剰受入ガード付き分割受入 → 検品ゲート → 棚入）・出庫（直発、ウェーブ、FEFO ロット控除） | ✅ | ✅ |
| 在庫エンジン（quant / move / lot、凍結、倉庫間転送、エイジングレポート、ダッシュボード） | ✅ | ✅ |
| マルチテナント基盤（組織・権限、承認レール、全チェーン監査、メッセージ、日中英） | ✅ | ✅ |
| サブスクリプション & 割当（プランカタログ / テナント契約 / 伝票・ユーザー割当ガード） | ✅ | ✅ |
| **オーナー別分離**（オーナーレベルの在庫・コスト分離、オーナー専用ロケーション） | — | ✅ |
| **課金エンジン & ウォレット**（複数計上基準の自動請求、精算、チャージ & 控除、残高不足出庫ガード） | — | ✅ |
| **越境 & 関税**（申告ライフサイクル、貿易書類、コンテナ入庫、FNSKU/再ラベル、箱別出荷） | — | ✅ |
| **逆物流 & VAS**（RMA クローズドループ、付加価値サービス注文 & 一括ラベリング） | — | ✅ |
| **シリアル番号**ライフサイクル追跡、循環棚卸ワークステーション | — | ✅ |
| **オープンエコシステム**（OpenAPI キー、Webhooks、データ import/export ジョブ、キャリアコネクタ、印刷テンプレートデザイナー） | — | ✅ |
| **レポート & BI**（セルフサービスダッシュボード、レポート購読、運営メトリクス）、監視アラート | — | ✅ |
| **エンタープライズガバナンス**（MFA、OAuth2 + PKCE、オンラインセッション、ランタイム設定センター） | — | ✅ |
| **運賃 & 輸送**（出荷伝票、送料設定、積込・引渡し） | — | ✅ |
| 導入 & サポート | コミュニティ | 導入 / データ移行 / トレーニング / 保守（年額制） |

**選び方：**

- **オープンソース版**：単一 / 少数の自社倉庫で、帳簿と現場の一致が最優先。開発チームがあり、深くカスタマイズしたい。まずコアループを回し、ビジネスの成長に合わせて進化させたい。
- **商用版**：課金ルールに従ってオーナーへ自動請求したい 3PL 倉庫。関税・頭越し・FNSKU 再ラベルを含む越境倉庫。キャリア / EC プラットフォーム / ERP との連携。導入と保守の保証が必要。

**アップグレードパス**：オープン版は `billing_event` フックを保持し、商用版と同一の基盤と在庫モデリングを共有——ビジネスの成長に応じて商用版へスムーズにアップグレードでき、履歴データも移行可能。作り直しは不要です。

**商用版トライアル**：ポータルとオンラインデモは [wms.gowind.cloud](https://wms.gowind.cloud/)。デモアカウントは下記の連絡先よりご請求ください。

## コア機能

### 組織 & 権限

| 機能 | 説明 |
|:---|:---|
| マルチテナント管理 | テナントの追加、有効化/無効化、データ分離。新規テナントの部門、ロール、管理者を自動初期化 |
| ユーザー管理 | ライフサイクル全体を管理、複数ロール/部署/役職のバインディング |
| ロール管理 | ロール & ロールグループ管理、メニュー/API/データ権限の設定 |
| 権限管理 | 権限グループ、メニューノード、権限ポイント、ポリシーエンジンによる認可、ボタンレベルの制御 |
| メニュー管理 | ディレクトリ/ページ/ボタンの 3 レベル設定、権限に基づく動的レンダリング |
| 部門 & 役職管理 | 複数レベルの部門ツリーと役職階層、ユーザーとの連携バインディング |
| 認証 & ログインポリシー | JWT の発行と検証、ログインポリシー設定、資格情報 & トークンキャッシュ管理 |

### システム & 運用

| 機能 | 説明 |
|:---|:---|
| 監査ログ | ログイン、操作、API 呼び出し、データアクセス、権限変更、ポリシー評価の全リンク監査 — 操作者、IP、パラメータ & 結果を記録 |
| ファイル管理 | ローカルまたはオブジェクトストレージへの統一アップロード/ダウンロード、プレビュー & グループ管理 |
| 辞書管理 | データ辞書カテゴリ & アイテム、連携する多言語翻訳 |
| サイト内メッセージ | 複数レベルのメッセージカテゴリ、対象配送 & 既読ステータス追跡、個人受信トレイ |
| タスクスケジューリング | Cron ジョブ管理、開始/一時停止/即時実行、実行履歴 & ログ |
| 多言語管理 | 言語管理、コンテンツ/メニュー/UI テキストの統一翻訳 |

### WMS 業務モジュール

| モジュール | 説明 |
|:---|:---|
| 入荷予定（ASN） | 予約 → 告知 → 分割受入（過剰受入を行レベル条件更新でブロック）→ 検品ゲート → 棚入（目標ロケーション別グループ）、PDA バーコード作業 |
| 在庫エンジン | quant（ロケーション×製品ユニーク）+ move（状態機械）+ move-line（実行記録）+ lot（ロット/有効期限）、移動平均コスト、デュアルトラック仮想ロケーション |
| 出庫直発 | 出庫伝票直接作成（引取先+明細）、確認 → 単一トランザクション検証、負在庫ガード付き原子控除 |
| FEFO ロット控除 | 指定なしの出庫は有効期限昇順でロット自動分割、不足時 409、受入時に有効期限記録 |
| ウェーブ実行 | 複数の確認済出庫伝票を一括実行（単一失敗は非ブロック、再試行可能、自動完了） |
| 在庫凍結 | 凍結行は出庫控除不可（転送は影響なし）、ワンクリック凍結/解除 |
| 倉庫間転送 | INTERNAL ピッキングで送元/宛先倉庫を指定（両方必須）、単一トランザクションで原子実行 |
| エイジングレポート | 最終入庫時点で在庫数量をバケット化（30/60/90/180+ 日）、倉庫フィルタ対応 |
| 経営ダッシュボード | 倉庫数 / SKU 数 / 在庫総量 / 移動数 / 低在庫リスト / 30 日トレンド |
| サブスクリプション & 割当 | プランカタログ + テナント契約 + 期限切れリードのみ + 月次伝票/ユーザー割当ガード |
| 承認レール（汎用） | 汎用承認スケルトン（多段フロー、自己承認禁止、承認結果をサイト内通知） |
| モバイル業務機能 | PDA スキャン：受入/棚入、出庫確認/検証、庫内移動、承認センター、経営ダッシュボード |

## テクノロジースタック

### バックエンド

| レイヤー | 技術 | 説明 |
|:---|:---|:---|
| 言語 | [Go 1.26+](https://go.dev/) | 高性能コンパイル言語 |
| フレームワーク | [go-kratos](https://go-kratos.dev/) | マイクロサービスフレームワーク |
| DI | 手書きアセンブリ (`wiring.go`) | DI フレームワークなし。`make register` が登録を補助 |
| ORM | [Ent](https://entgo.io/) | Go エンティティフレームワーク |
| データベース | [PostgreSQL](https://www.postgresql.org/) | リレーショナルデータベース |
| キャッシュ | [Redis](https://redis.io/) | インメモリデータストア |
| オブジェクトストレージ | [MinIO](https://min.io/) | S3 互換オブジェクトストレージ |
| サービスレジストリ | [Etcd](https://etcd.io/) | サービスディスカバリ & 設定管理 |
| トレーシング | [Jaeger](https://www.jaegertracing.io/) + [OpenTelemetry](https://opentelemetry.io/) | 分散オブザーバビリティ |
| API 定義 | [Protobuf](https://protobuf.dev/) + [buf.build](https://buf.build/) | コントラクトファースト API 設計 |

### 管理コンソールフロントエンド

| 技術 | 説明 |
|:---|:---|
| [Vue 3](https://vuejs.org/) | プログレッシブフロントエンドフレームワーク |
| [TypeScript](https://www.typescriptlang.org/) | 型安全開発 |
| [Ant Design Vue](https://antdv.com/) | エンタープライズ UI コンポーネントライブラリ |
| [Vben Admin](https://doc.vben.pro/) | 管理画面フレームワーク |

### モバイルフロントエンド

| バージョン | 技術スタック | 用途 |
|:---|:---|:---|
| Flutter | [Flutter](https://flutter.dev/) + [BLoC](https://bloclibrary.dev/) | クロスプラットフォームネイティブアプリ |

## プロジェクト構造

```
go-wind-wms/
├── backend/                        # バックエンドサービス
│   ├── api/                        # Protobuf API 定義 & 生成コード
│   │   ├── protos/                 # .proto ソースファイル
│   │   └── gen/                    # 生成コード (Go / Dart / OpenAPI)
│   ├── app/
│   │   ├── admin/service/          # 管理用 BFF (HTTP/gRPC)
│   │   ├── app/service/            # モバイル用 BFF (HTTP/gRPC)
│   │   └── core/service/           # コアサービス (ビジネスロジック + データ層)
│   ├── pkg/                        # 共通パッケージ (認可/暗号化/イベントバス/JWT/ミドルウェア/OSS...)
│   └── scripts/                    # デプロイスクリプト (Docker/環境設定)
├── frontend/
│   ├── admin/                      # 管理コンソールフロントエンド (Vue3 + Ant Design Vue + Vben Admin)
│   └── app/
│       └── flutter_app/            # モバイルアプリ (Flutter クロスプラットフォームネイティブ)
└── LICENSE
```

## クイックスタート

### 前提条件

- Go 1.26+
- Docker & Docker Compose
- Node.js 22 LTS & pnpm
- Flutter SDK
- buf (Protobuf ツールチェーン)

### 1. 依存サービスの起動

```bash
cd backend

# Windows
.\scripts\docker\libs_only.ps1

# Linux / macOS
./scripts/docker/libs_only.sh
```

### 2. バックエンドの起動

```bash
# 推奨：gow CLI を使用（scripts/env/install_unix_dev.sh によりインストール）
gow run admin   # 管理 BFF（REST :6900）
gow run core    # コア業務サービス（唯一 DB に接続するサービス、必須）
gow run app     # モバイル BFF（REST :6700、PDA が使用）
```

> admin/app は DB に直接接続せず、etcd 経由で core-service を発見して業務リクエストを転送します。BFF だけ起動して core を起動しない場合、業務 API はすべて利用できません。本番デプロイと運用（PM2 / HTTPS / バックアップ / セキュリティチェックリスト）は[デプロイ運用ガイド](./docs/deployment.md)を参照してください。

### 3. フロントエンドの起動

```bash
# 管理コンソール
cd frontend/admin
pnpm install
pnpm dev

# モバイルアプリ (Flutter)
cd frontend/app/flutter_app
flutter pub get
flutter run
```

### よく使うコマンド

```bash
cd backend

# Protobuf API コードの生成
make api

# OpenAPI ドキュメントの生成
make openapi

# 全コードの生成 (ent + api + openapi)
make gen

# 全サービスのビルド
make build

# テストの実行
make test
```

> 開発ワークフローの詳細は [バックエンドドキュメント](./backend/README.md) と [スクリプトガイド](./backend/scripts/WORKFLOWS_AND_BEST_PRACTICES.md) を参照してください。

## お問い合わせ

- WeChat 個人アカウント：`yang_lin_bo`
  - オープンソースの利用 / 改造：備考 `go-wind-wms`
  - 商用版 / プライベート導入 / 実装：備考 `商用版`

## コントリビューション

以下のような貢献を歓迎します：

- [Issue](../../issues) の提出：バグ報告や機能提案
- [Pull Request](../../pulls) の提出：修正や新機能の追加
- ドキュメントや翻訳の改善
- 利用経験の共有

## ライセンス

このプロジェクトは [MIT License](./LICENSE) の下で公開されています。

## 謝辞

[![JetBrains](https://resources.jetbrains.com/storage/products/company/brand/logos/jb_beam.svg)](https://jb.gg/OpenSource)

[JetBrains](https://jb.gg/OpenSource) から無料の GoLand & WebStorm オープンソースライセンスを提供していただき、感謝いたします。
