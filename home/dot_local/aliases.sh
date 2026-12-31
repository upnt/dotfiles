# shellcheck shell=bash
# 対話的なシェルの共通のエイリアスと関数。zsh（~/.local/zsh/.zshrc）と
# bash（~/.local/bash/.bash_aliases）の両方から読むので、どちらでも動く書き方にする。

# tmux の最後のペインを exit で閉じるときは確認する（引数の終了コードはそのまま使う）
confirm_exit() {
  local last_status=${1:-$?}
  if [ -n "${TMUX:-}" ] && [ "$(tmux list-panes -s | wc -l)" -eq 1 ]; then
    printf 'セッションを終了しますか？(y/N): '
    read -r answer
    [ "$answer" = y ] || return 0
  fi
  builtin exit "$last_status"
}
alias exit=confirm_exit

# Add an "alert" alias for long running commands.  Use like so:
#   sleep 10; alert
# notify-send（libnotify）がある Linux のデスクトップだけ
if command -v notify-send >/dev/null 2>&1; then
  alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'
fi

# 置き換えても同じ引数で使えるものだけ置き換える（出力の見た目は変わってよい）。
# grep / find は rg / fd と引数が違うので残す。
if command -v bat >/dev/null 2>&1; then
  alias cat='bat'
fi

if command -v lsd >/dev/null 2>&1; then
  alias ls='lsd -l --blocks "git,user,group,name"'
  alias ll='lsd -l'
  alias lt='lsd --tree --depth 2 --blocks "name"'
else
  alias ll='ls -alF'
  alias lt='tree -L 2'
fi
alias la='ls -A'

if command -v fzf >/dev/null 2>&1; then
  alias fzf='fzf --tmux 90% --style full'

  # ファイルを選んでエディタで開く
  fe() {
    local file
    file=$(command fd -t f --hidden --exclude=".git/" --color=always |
      command fzf --ansi --reverse --preview 'bat --color=always {}' --preview-window=up:60%)
    if [ -n "$file" ]; then
      "$EDITOR" "$file"
    fi
  }
fi
