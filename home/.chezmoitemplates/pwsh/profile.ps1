# 標準のコマンド（ls, cat など）は置き換えない。新しい名前を足すだけにする（Unix の aliases.sh と同じ）
function ll { lsd -l @args }
function lt { lsd --tree --depth 2 @args }

# ghq のリポジトリを fzf で選んで移動する（Unix の tm にあたる。Windows には tmux がないので移動だけ）
function tm
{
    $dir = ghq list --full-path | fzf --prompt='repo> '
    if ($dir) {
        Set-Location $dir
    }
}

Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
Set-PSReadLineKeyHandler -Key 'Ctrl+j' -Function HistorySearchForward
Set-PSReadLineKeyHandler -Key 'Ctrl+k' -Function HistorySearchBackward

$Env:FZF_DEFAULT_OPTS = '--style full'

# 補完は同梱せず、入っている chezmoi 自身に生成させる（版のずれを防ぐ）
if (Get-Command chezmoi -ErrorAction SilentlyContinue) {
    chezmoi completion powershell | Out-String | Invoke-Expression
}

# プロンプト（PowerShell Gallery のモジュール。`Install-Module pure-pwsh` で入れる。docs/install.md を参照）
Import-Module pure-pwsh -ErrorAction SilentlyContinue
