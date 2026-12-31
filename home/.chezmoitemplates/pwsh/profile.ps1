# 置き換えても同じ引数で使えるものだけ置き換える（grep / find は rg / fd と引数が違うので残す。Unix の aliases.sh と同じ方針）
$_HAS = @{}

$oldPreference = $ErrorActionPreference
foreach ($cmd in 'lsd', 'bat')
{
    $ErrorActionPreference = 'stop'
    try {
        if(Get-Command $cmd) {
            $_HAS.add($cmd, $true)
        }
    }
    catch {
        $_HAS.add($cmd, $false)
    }
    finally {
        $ErrorActionPreference = $oldPreference
    }
}

if ( $_HAS['bat'] )
{
    Set-Alias -Name cat -Value bat -Option AllScope
}

if ( $_HAS['lsd'] )
{
    function _ls
    {
        lsd -l --blocks "git,name" $args
    }
    $null = (Set-Alias -Name ls -Value _ls -O AllScope)
    function ll
    {
        lsd --long $args
    }
    function lt
    {
        lsd --tree $args
    }
    function la
    {
        lsd --all $args
    }
}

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

$Env:GHQ_ROOT = "$HOME\workspace"
# 補完は同梱せず、入っている chezmoi 自身に生成させる（版のずれを防ぐ）
if (Get-Command chezmoi -ErrorAction SilentlyContinue) {
    chezmoi completion powershell | Out-String | Invoke-Expression
}

# プロンプト（PowerShell Gallery のモジュール。`Install-Module pure-pwsh` で入れる。README を参照）
Import-Module pure-pwsh -ErrorAction SilentlyContinue
