# インストール済みツール

`provision/` で導入されるパッケージ一覧と、必要に応じて手動で追加するツールのリファレンス。

## Lima 標準同梱

`sandbox.yaml` で `containerd` セクションを明示していないため、Lima デフォルト動作により **rootless 構成の containerd + nerdctl が自動でインストール** される。`/usr/local/bin/` 配下に配置され、ユーザモードの systemd unit (`~/.config/systemd/user/containerd.service`) で常駐する。

| ツール | 主要コマンド | 概要 |
|---|---|---|
| `containerd` | `containerd` | OCI 準拠のコンテナランタイム（rootless） |
| `nerdctl` | `nerdctl` | Docker CLI 互換のフロントエンド。`nerdctl run` / `nerdctl compose up` 等は `docker` / `docker compose` とほぼ同じ感覚で使える |

```sh
# Docker / docker-compose の代替として
nerdctl run --rm -it debian:trixie bash
nerdctl compose up -d
nerdctl ps
```

Docker CLI と完全互換ではない部分（buildkit の差異、一部フラグ等）があるが、開発用途の大部分は問題なくカバーできる。

## システム (apt) — `provision/system.sh`

| パッケージ | 主要コマンド | 概要 |
|---|---|---|
| `gh` | `gh` | GitHub CLI |
| `mise` | `mise` | ランタイム/ツールのバージョン管理（下記 mise 管理セクション参照） |
| `ripgrep` | `rg` | 高速 grep |
| `fd-find` | `fd` | 高速 find（バイナリ名は `fdfind`、`~/.local/bin/fd` に symlink） |
| `eza` | `eza` | モダンな `ls` 代替（アイコン表示は Nerd Font 必須・[README](README.md#host-側のフォント) 参照） |
| `bat` | `bat` | シンタックスハイライト付き `cat`（バイナリ名は `batcat`、`~/.local/bin/bat` に symlink） |
| `zoxide` | `z` | frecency ベースの賢い `cd`（`.zshrc` で `zoxide init zsh` 済み） |
| `fzf` | `fzf` | あいまい検索（`Ctrl-R` 履歴 / `Ctrl-T` ファイル / `Alt-C` ディレクトリ） |
| `btop` | `btop` | リソースモニタ TUI |
| `git-delta` | `delta` | git diff の見やすい pager |
| `jq` | `jq` | JSON 処理 |
| `shellcheck` | `shellcheck` | シェルスクリプト lint |
| `shfmt` | `shfmt` | シェルスクリプト formatter |
| `build-essential` | `gcc` / `make` 等 | cgo・ネイティブビルド用 |
| `pkg-config` | `pkg-config` | ネイティブビルド時のライブラリメタデータ解決 |
| `tmux` | `tmux` | ターミナルマルチプレクサ |
| `direnv` | `direnv` | ディレクトリ単位の env 自動切替（`.zshrc` にフック追加済み） |
| `dnsutils` | `dig` / `nslookup` | DNS デバッグ |
| `net-tools` | `netstat` / `ifconfig` 等 | レガシーなネットワーク CLI |
| `iproute2` | `ip` / `ss` 等 | モダンなネットワーク CLI |
| `zsh` | `zsh` | Z shell（ユーザのデフォルトシェルに設定） |
| `zsh-autosuggestions` | (zsh plugin) | コマンド履歴からの inline 補完サジェスト |
| `zsh-syntax-highlighting` | (zsh plugin) | コマンド入力中のシンタックスチェック表示 |

## ユーザ (curl) — `provision/user.sh`

| ツール | 配置 | 概要 |
|---|---|---|
| Claude Code CLI | `~/.local/bin/claude` | Anthropic 公式 CLI |

## mise 管理 — `provision/user.sh`

`mise use -g` で全ユーザ共通設定として登録。バージョンを上げるときは `mise upgrade` で一括更新。

| ツール | 概要 |
|---|---|
| `go` | Go ランタイム |
| `node` | Node.js |
| `rust` | Rust ツールチェイン（`rustc` / `cargo` 等） |
| `yq` | YAML 版 jq（mikefarah/yq, Go 版） |
| `uv` | Python インタプリタ + パッケージマネージャ（`uv python install` でインタプリタ管理、`uv run` / `uv sync` で依存管理） |
| `bun` | 高速な JS ランタイム + パッケージマネージャ |
| `starship` | クロスシェル対応プロンプト（`.zshrc` で `starship init zsh` 済み） |
| `glow` | ターミナルでの markdown プレビュー |
| `dust` | `du` の見やすい代替 |
| `duf` | `df` の見やすい代替 |

## 必要に応じて手動インストールするツール

provision には含まれていないが、用途によって個別にインストールする想定のツール群。

### apt 系（要 sudo）

```sh
# PostgreSQL / MySQL クライアント
sudo apt-get update
sudo apt-get install -y postgresql-client default-mysql-client
```

| パッケージ | 主要コマンド | 用途 |
|---|---|---|
| `postgresql-client` | `psql` / `pg_dump` | PostgreSQL クライアント |
| `default-mysql-client` | `mysql` | MySQL クライアント（実体は MariaDB の client、互換） |

### Google Cloud SDK（apt、要 sudo）

公式 apt リポジトリは provision 時に設定済みなので、必要時に `apt-get install` するだけで導入できる。gcloud はコンポーネント管理・補完セットアップ・サイズの観点から apt 配布の方が扱いやすいため、mise には乗せていない。公式手順: <https://docs.cloud.google.com/sdk/docs/install-sdk?hl=ja>

```sh
sudo apt-get install -y google-cloud-cli
```

| パッケージ | 主要コマンド | 用途 |
|---|---|---|
| `google-cloud-cli` | `gcloud` | Google Cloud Platform CLI |

#### 主要な追加コンポーネント

apt 配布版では `gcloud components install <name>` が使えない代わりに、コンポーネント単位の apt パッケージで導入する（`google-cloud-cli-` プレフィックス）。

```sh
# 例: GKE で kubectl を使うのに必須の auth プラグイン
sudo apt-get install -y google-cloud-cli-gke-gcloud-auth-plugin
```

| パッケージ | 主要コマンド | 用途 |
|---|---|---|
| `google-cloud-cli-gke-gcloud-auth-plugin` | `gke-gcloud-auth-plugin` | GKE クラスタへの `kubectl` 認証（GKE 利用者はほぼ必須） |
| `google-cloud-cli-cbt` | `cbt` | Bigtable CLI |
| `google-cloud-cli-cloud-run-proxy` | `cloud-run-proxy` | private (IAM 制限付き) Cloud Run サービスへの認証付きローカルプロキシ |

利用可能な全コンポーネントは `apt-cache search google-cloud-cli-` で一覧できる（`*-emulator` 系や `terraform-tools` 等もある）。

**注:** Pub/Sub / Firestore / Spanner / Bigtable などのエミュレータは、apt コンポーネントで入れるより **公式の Docker イメージを `nerdctl compose` で起動** する運用が一般的（バージョン固定・チーム共有・他サービスとの組合せが容易）。例:

```yaml
# compose.yml の一例
services:
  spanner:
    image: gcr.io/cloud-spanner-emulator/emulator
    ports: ["9010:9010", "9020:9020"]
  pubsub:
    image: gcr.io/google.com/cloudsdktool/google-cloud-cli:emulators
    command: gcloud beta emulators pubsub start --host-port=0.0.0.0:8085
    ports: ["8085:8085"]
```

### mise 系

```sh
# AWS / GitHub / git ワークフロー系
mise use -g awscli@latest lazygit@latest aqua:dlvhdr/gh-dash@latest

# IaC
mise use -g terraform@latest

# Protocol Buffers
mise use -g buf@latest
mise use -g go:google.golang.org/protobuf/cmd/protoc-gen-go@latest
mise use -g go:connectrpc.com/connect/cmd/protoc-gen-connect-go@latest

# Kubernetes
mise use -g kubectl@latest helm@latest k9s@latest

# Cloud Spanner
mise use -g go:github.com/cloudspannerecosystem/spanner-cli@latest
mise use -g github:cloudspannerecosystem/wrench@latest

# D2（ダイアグラム生成）
mise use -g d2@latest
```

| ツール | 用途 | mise 指定 |
|---|---|---|
| `awscli` | AWS 公式 CLI v2 | `awscli@latest` |
| `lazygit` | git 操作 TUI | `lazygit@latest` |
| `gh-dash` | GitHub Issue / PR ダッシュボード TUI | `aqua:dlvhdr/gh-dash@latest`（mise 標準 registry に無いため aqua backend で取得） |
| `terraform` | IaC（HashiCorp）。プロジェクト毎の `.mise.toml` でバージョン固定可 | `terraform@latest` |
| `buf` | Protocol Buffers のビルド・lint（コード生成には別途 protoc プラグインが必要） | `buf@latest` |
| `protoc-gen-go` | Protobuf messages の Go コード生成（`buf generate` から呼ばれる） | `go:google.golang.org/protobuf/cmd/protoc-gen-go@latest` |
| `protoc-gen-connect-go` | Connect サービス stub の Go コード生成（`buf generate` から呼ばれる） | `go:connectrpc.com/connect/cmd/protoc-gen-connect-go@latest` |
| `kubectl` | Kubernetes CLI | `kubectl@latest` |
| `helm` | Kubernetes パッケージマネージャ | `helm@latest` |
| `k9s` | Kubernetes クラスタ操作 TUI | `k9s@latest` |
| `spanner-cli` | Cloud Spanner のインタラクティブ CLI | `go:github.com/cloudspannerecosystem/spanner-cli@latest` |
| `wrench` | Cloud Spanner のスキーママイグレーション | `github:cloudspannerecosystem/wrench@latest` |
| `d2` | テキストからダイアグラムを生成（terrastruct/d2） | `d2@latest` |
