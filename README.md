# lima-sandbox

macOS 上に「使い捨て可能な開発用 Linux サンドボックス」を Lima で立ち上げるためのテンプレート。Debian 13 (trixie) + provision スクリプトで、起動から数分でモダンな CLI と主要ランタイムが揃った環境が手に入る。

## 特徴

- **隔離性重視のサンドボックス** — ホスト `~` などのマウントを行わない。ファイル受け渡しは `scp` / `rsync` で明示的に
- **モダン CLI 標準装備** — zsh + starship + eza / bat / fd / rg / fzf / zoxide / lazygit / btop / shellcheck …
- **mise でランタイム管理** — go / node / rust / bun / uv (Python) など主要言語、`mise upgrade` で一括更新
- **クラウド/IaC は opt-in** — `gcloud` / `terraform` / `awscli` などは必要な人だけが後付けで導入（apt repo は事前設定済）
- **コンテナランタイム** — Lima 標準の rootless containerd + nerdctl をそのまま利用。`docker` / `docker compose` の代わりに `nerdctl` / `nerdctl compose` が使える
- **Claude Code CLI 同梱** — `bypassPermissions` モードで起動（サンドボックス内限定運用が前提、後述）
- **マルチアーキ対応** — Apple Silicon / Intel 両対応の Debian cloud image

## 動作要件

- macOS 13 Ventura 以降（`vmType: vz` のため）
- [Lima](https://lima-vm.io/) 1.0 以降
- 約 100 GiB の空きディスク、6 vCPU / 12 GiB RAM を割り当てられること（`sandbox.yaml` で変更可能）

```sh
brew install lima
```

## クイックスタート

```sh
git clone <this-repo> ~/lima/sandbox
cd ~/lima/sandbox

# VM 作成（provision はここで一度だけ実行される。完了まで 5〜10 分程度）
limactl create --name=sandbox sandbox.yaml
limactl start sandbox

# provision 中に張られた bash 接続を切って、新しい zsh セッションで繋ぎ直す
ssh -O exit lima-sandbox 2>/dev/null

# ~/.ssh/config に `Include ~/.lima/*/ssh.config` を追加した上で
ssh lima-sandbox

# --- 以下は VM 内で実行 ---
# 作業用ディレクトリを切ってからリポジトリを置くのを推奨（home を散らかさない）
mkdir -p ~/work && cd ~/work
git clone <your-repo>
```

詳細手順と `ssh -O exit` を打つ理由は以下の各セクションを参照。

## 構成

| パス | 役割 |
|---|---|
| `sandbox.yaml` | Lima VM 定義（CPU/メモリ/ディスク、マウント、ポート転送、provision 参照） |
| `provision/system.sh` | system モード: apt 系・root 権限が必要なインストール |
| `provision/user.sh` | user モード: curl 系の $HOME 配下インストール、mise 管理ツール、`~/.claude/settings.local.json` と `~/.claude/CLAUDE.md` 生成 |

## インストール済みツール

provision で導入されるパッケージと、手動追加するツールの一覧は [PACKAGES.md](PACKAGES.md) を参照。

## VM のライフサイクル

```sh
# 作成（初回のみ。provision はここで実行される）
limactl create --name=sandbox sandbox.yaml

# 起動 / 停止
limactl start sandbox
limactl stop sandbox

# シェル接続
limactl shell sandbox

# 削除（やり直したいとき）
limactl stop sandbox
limactl delete sandbox

# 再作成時は新しい VM に SSH する前に古い多重化接続を切る（詳細は次節）
ssh -O exit lima-sandbox
```

## `ssh -O exit` を打つ理由（zsh で繋ぐためのリセット）

Lima は `~/.lima/<name>/ssh.config` で **ControlMaster (SSH 接続の多重化)** を有効にしている。2 回目以降の `ssh` / `scp` を爆速にする利点がある一方、副作用として「**過去のシェル状態がそのまま再利用される**」現象が起きる。具体的には:

- **VM 作成直後** — provision は VM のデフォルトシェルである **bash** で SSH 接続を張って実行される。provision 内で `chsh -s zsh` してデフォルトを zsh に切り替えるが、既に張られている ControlMaster セッションは bash のまま居座る。そのまま `ssh lima-sandbox` してもマスターを再利用して **bash で繋がってしまう**
- **VM 再作成時** — `delete && create` で VM そのものを作り直しても古いマスター接続は残り、古いセッションを掴んでしまう / ホスト鍵不一致で弾かれる

どちらのケースも対処は同じ。**最初に SSH する前にマスターを一度切る:**

```sh
ssh -O exit lima-sandbox
```

これで次の `ssh lima-sandbox` は新規接続となり、変更後のデフォルトシェル（zsh）で繋がる。

ControlMaster の関連コマンド（`ssh -O check` で生存確認、`-O stop` で新規だけ拒否、など）の詳細は `man ssh_config` 参照。

## VM 作成後の初期設定

provision には個人情報を含めていないため、初回起動後に VM 内で以下を設定する。

```sh
# git のグローバル設定
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"

# gh 認証（gcloud / aws などは追加インストール後に各自実施。PACKAGES.md 参照）
gh auth login
```

## Claude Code の `bypassPermissions` について

provision で `~/.claude/settings.local.json` に `defaultMode: bypassPermissions` を書き込んでいる。これは Claude Code の Bash / Write / Edit などの全ツール呼び出しを **確認プロンプトなしで自動承認** する設定で、サンドボックス VM のように「壊れても作り直せる隔離環境」だからこそ採用している。

**注意点:**

- ホスト macOS や本番マシンに同じ設定をそのまま持ち込まないこと
- VM 内に `git push` 権限を持つ認証情報（`gh auth`、SSH 秘密鍵）を入れて運用する場合、リポジトリ／CI 側の権限境界で守ることが前提
- 既定の `deny` 一覧（`~/.claude/settings.local.json` で編集可）:
  - **システム改変**: `sudo*` / `mise*` — apt パッケージ追加・グローバルランタイム変更は人間が手動で実行
  - **破壊操作**: `rm -rf /*` / `rm -rf ~/.*` / `rm -rf $HOME*` — VM 全消し・隠しファイル丸ごと削除を防ぐ
  - **外部スクリプトの実行**: `* | bash` / `* | sh` / `curl * | *` / `wget * | *` — 任意スクリプトのダウンロード実行を禁止
  - **PR 自動マージ**: `gh pr merge*` 系

同じファイルで以下も併せて設定している:

- `includeCoAuthoredBy: false` — `git commit` のメッセージに Claude を共著者として書かない
- `statusLine` — Claude のプロンプト下に「カレントディレクトリ名 | 現在の git ブランチ」を表示

通常モードに戻したい場合は `~/.claude/settings.local.json` を削除するか `defaultMode` を `default` に書き換える。

### Claude へのツール構成案内 (`~/.claude/CLAUDE.md`)

provision で `~/.claude/CLAUDE.md` も配置している。これは Claude Code が起動時に自動で読むユーザレベル指示で、「この VM では `grep -r` ではなく `rg` を、`find` ではなく `fd` を使うこと」「`docker` ではなく `nerdctl` を使うこと」などを Claude に伝える。

不要なら削除して構わない。プロジェクトごとに上書きしたい場合はリポジトリ直下の `CLAUDE.md` で同名キーを書けばそちらが優先される。

## Host 側のフォント

VM 内の `eza --icons` / `starship` などはアイコン用に Nerd Font の追加グリフを使う。SSH 接続時のグリフ描画はホスト（macOS）側のターミナルが行うため、フォントは **ホスト側** に入れる（VM 内には不要）。

```sh
# 例: JetBrainsMono Nerd Font
brew install --cask font-jetbrains-mono-nerd-font
```

インストール後、ターミナル / Zed の設定で以下のファミリ名を指定する。

| 用途 | ファミリ名 | 備考 |
|---|---|---|
| ターミナル | `JetBrainsMono Nerd Font Mono` | アイコンを 1 セル幅に圧縮。eza のレイアウトが崩れない |
| エディタ | `JetBrainsMono Nerd Font` | 通常はこちら |

Zed の場合は `~/.config/zed/settings.json` に以下を追記する。

```json
{
  "buffer_font_family": "JetBrainsMono Nerd Font",
  "terminal": {
    "font_family": "JetBrainsMono Nerd Font Mono"
  }
}
```

## Host 側 ~/.ssh/config

`ssh lima-sandbox` / `scp` / VS Code Remote-SSH などから使えるように、`~/.ssh/config` の **先頭**（どの `Host` / `Match` よりも前）に以下の行を追加する。

```
Include ~/.lima/*/ssh.config
```

末尾だと直前の `Host` ブロックのスコープを引き継いで読み込まれない場合があるため、必ず先頭に置く。

## ホスト ⇔ VM のファイル受け渡し

サンドボックスとしての隔離性を保つため、ホスト home などのマウントは行わない。ファイルを移動したい場合は必要時に `scp` / `rsync` で明示的にコピーする。

```sh
# host → VM
scp ./local-file.txt lima-sandbox:~/
rsync -av ./mydir/ lima-sandbox:~/mydir/

# VM → host
scp lima-sandbox:~/result.log .
rsync -av lima-sandbox:~/output/ ./output/
```

`lima-sandbox` は `~/.ssh/config` 経由で解決される（[後述](#host-側-sshconfig)）。

## ライセンス

MIT License — 詳細は [LICENSE](LICENSE) を参照。
