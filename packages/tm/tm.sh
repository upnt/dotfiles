# ghq のリポジトリを fzf で選び、そのリポジトリの tmux セッションに移る（なければ作る）。
# tmux の外でも中（prefix + g の popup）でも使える。
# セッション名はリポジトリ名。別の owner の同名リポジトリと衝突したときは owner_repo にする。

dir=$(ghq list --full-path | fzf --prompt='repo> ' --preview 'ls -A {}') || exit 0

# このリポジトリのセッションがすでにあれば、名前によらずそれを使う
# （衝突して owner_repo で作ったあと、元の repo のセッションが閉じられていても二重に作らない）
name=
while IFS=$'\t' read -r path session; do
  if [ "$path" = "$dir" ]; then
    name=$session
    break
  fi
done < <(tmux list-sessions -F "#{session_path}"$'\t'"#{session_name}" 2>/dev/null || true)

if [ -z "$name" ]; then
  # tmux のセッション名に "." と ":" は使えない
  name=$(basename "$dir" | tr '.:' '__')
  if tmux has-session -t "=$name" 2>/dev/null; then
    name=$(basename "$(dirname "$dir")")_$name
    name=$(printf '%s' "$name" | tr '.:' '__')
  fi
  tmux new-session -d -s "$name" -c "$dir"
fi

if [ -n "${TMUX:-}" ]; then
  tmux switch-client -t "=$name"
else
  exec tmux attach-session -t "=$name"
fi
