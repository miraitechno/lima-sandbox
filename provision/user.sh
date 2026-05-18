#!/bin/bash
# user-mode provision: curl 系を $HOME 配下にインストール
set -eux -o pipefail

# Claude Code CLI
curl -fsSL https://claude.ai/install.sh | bash

# zsh: 基本設定 + mise / direnv / starship のシェル統合
cat >> ~/.zshrc <<'EOF'

# PATH (~/.local/bin: fd / bat / claude などの symlink 置き場)
typeset -U path
path=(~/.local/bin $path)

# History
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY HIST_IGNORE_DUPS

# Aliases
alias ls='eza --icons --group-directories-first'
alias ll='eza -l --icons --group-directories-first --git --time-style=iso'
alias la='eza -la --icons --group-directories-first --git --time-style=iso'
alias tree='eza --tree --icons'

# Shell integrations (mise activate must precede compinit)
eval "$(mise activate zsh)"
eval "$(direnv hook zsh)"
eval "$(starship init zsh)"
eval "$(zoxide init zsh)"

# fzf (key-bindings: Ctrl-R / Ctrl-T / Alt-C, plus completion)
source /usr/share/doc/fzf/examples/key-bindings.zsh
source /usr/share/doc/fzf/examples/completion.zsh

# Completion
autoload -Uz compinit && compinit

# zsh enhancements (syntax-highlighting は最後に source する必要あり)
source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
EOF

# デフォルトシェルを zsh に変更
sudo chsh -s "$(command -v zsh)" "$USER"

# mise: ランタイム/ツールをグローバルにインストール
mise use -g \
  go@latest \
  node@latest \
  rust@latest \
  yq@latest \
  uv@latest \
  bun@latest \
  starship@latest \
  glow@latest \
  dust@latest \
  duf@latest

# fd-find / bat のバイナリ名を fd / bat で使えるようにする
mkdir -p ~/.local/bin
ln -sf "$(command -v fdfind)" ~/.local/bin/fd
ln -sf "$(command -v batcat)" ~/.local/bin/bat

# Claude Code 設定ファイル（既存があれば尊重）
mkdir -p ~/.claude
if [ ! -f ~/.claude/settings.json ]; then
  cat > ~/.claude/settings.json <<'EOF'
{
  "permissions": {
    "defaultMode": "bypassPermissions",
    "deny": [
      "Bash(sudo*)",
      "Bash(mise*)",
      "Bash(rm -rf /*)",
      "Bash(rm -rf ~/.*)",
      "Bash(rm -rf $HOME*)",
      "Bash(* | bash)",
      "Bash(* | sh)",
      "Bash(curl * | *)",
      "Bash(wget * | *)",
      "Bash(gh pr merge*)",
      "Bash(gh api * --method PUT */pulls/*/merge*)",
      "Bash(gh api * -X PUT */pulls/*/merge*)"
    ]
  },
  "includeCoAuthoredBy": false,
  "statusLine": {
    "type": "command",
    "command": "echo \"$(basename $(pwd)) | $(git branch --show-current 2>/dev/null || echo no-git)\""
  }
}
EOF
fi

# Claude にこの VM 環境のツール構成を伝える（既存があれば尊重）
if [ ! -f ~/.claude/CLAUDE.md ]; then
  cat > ~/.claude/CLAUDE.md <<'EOF'
# サンドボックス VM 環境

このマシンは Lima で立ち上げた開発用サンドボックス VM (Debian 13)。

## 検索・ファイル
- `rg` `fdfind` `jq` `yq` `eza` `bat` `glow` `dust` `duf` をインストール済み
- `rg` (ripgrep) を `grep -r` の代わりに
- `fd` を `find` の代わりに

## 閲覧
- ファイル内容を人間が読む用途では `bat` (シンタックスハイライト付き)。パイプで後段処理する場合は `cat`
- `ls` と `tree` は eza にエイリアス済み。スクリプトで安定した出力が欲しい場合は `command ls` か `eza` を直接呼ぶ

## コンテナ
- `docker` は入っていない。`nerdctl` / `nerdctl compose` を使う（rootless containerd が常駐）

EOF
fi
