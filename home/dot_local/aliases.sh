# shellcheck shell=bash
# 対話的なシェルのエイリアス。zsh（~/.local/zsh/.zshrc）と bash（~/.local/bash/.bashrc）の両方から読む。
# 標準のコマンド（ls, cat, exit など）は置き換えない。新しい名前を足すだけにし、
# 表示の設定はツール自身の設定ファイル（~/.config/lsd/config.yaml など）に書く。
alias ll='lsd -l'
alias lt='lsd --tree --depth 2'
