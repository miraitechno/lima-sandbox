#!/bin/bash
# system-mode provision: apt 系をまとめてインストール
set -eux -o pipefail

# 前提パッケージ
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  ca-certificates curl gnupg unzip

install -dm 755 /etc/apt/keyrings
install -dm 755 /etc/apt/sources.list.d
ARCH="$(dpkg --print-architecture)"

# gh (GitHub CLI)
# https://github.com/cli/cli/blob/trunk/docs/install_linux.md#debian
curl -fsSL -o /etc/apt/keyrings/githubcli-archive-keyring.gpg \
  https://cli.github.com/packages/githubcli-archive-keyring.gpg
chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
echo "deb [arch=${ARCH} signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
  > /etc/apt/sources.list.d/github-cli.list

# mise
# https://mise.jdx.dev/getting-started.html
curl -fsSL https://mise.jdx.dev/gpg-key.pub \
  | gpg --dearmor > /etc/apt/keyrings/mise-archive-keyring.gpg
echo "deb [signed-by=/etc/apt/keyrings/mise-archive-keyring.gpg arch=${ARCH}] https://mise.jdx.dev/deb stable main" \
  > /etc/apt/sources.list.d/mise.list

# Google Cloud SDK (リポジトリのみ追加。実際の `google-cloud-cli` インストールは
# オプション扱いで PACKAGES.md 参照)
# https://cloud.google.com/sdk/docs/install-sdk?hl=ja#deb
curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg \
  | gpg --dearmor > /etc/apt/keyrings/cloud.google.gpg
echo "deb [signed-by=/etc/apt/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" \
  > /etc/apt/sources.list.d/google-cloud-sdk.list

# まとめて install
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  apt-transport-https \
  gh \
  mise \
  ripgrep \
  fd-find \
  eza \
  bat \
  zoxide \
  fzf \
  btop \
  git-delta \
  jq \
  shellcheck \
  shfmt \
  build-essential \
  pkg-config \
  tmux \
  direnv \
  dnsutils \
  net-tools \
  iproute2 \
  zsh \
  zsh-autosuggestions \
  zsh-syntax-highlighting
