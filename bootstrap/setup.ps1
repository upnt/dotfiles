# Windows のセットアップ。何度実行してもよい（更新にも使う）。
#   1. packages/windows.winget のパッケージを入れる
#   2. 入っているパッケージを更新する
#   3. ~/.local/bin を PATH に追加する
#   4. chezmoi で設定ファイルを置く
#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
chcp 65001 | Out-Null

$RepoDir = Split-Path -Parent $PSScriptRoot

# リポジトリを最新にする（全マシンを同じ設定に揃える）
if (-not $env:DOTFILES_NO_PULL) {
    git -C $RepoDir rev-parse --abbrev-ref "@{u}" 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Output "Skipping git pull (no upstream branch)"
    } elseif (git -C $RepoDir status --porcelain) {
        Write-Output "Skipping git pull (uncommitted changes)"
    } else {
        Write-Output "Updating repository"
        git -C $RepoDir pull --ff-only
    }
}

Write-Output "Applying packages/windows.winget"
winget configure -f (Join-Path $RepoDir "packages\windows.winget") --accept-configuration-agreements --disable-interactivity

# Visual Studio はワークロードの指定が winget configure ではできないため個別に入れる
if (-not (winget list --id Microsoft.VisualStudio.2022.Community --exact --disable-interactivity | Select-String "Microsoft.VisualStudio.2022.Community")) {
    Write-Output "Installing Visual Studio 2022 Community"
    winget install --id Microsoft.VisualStudio.2022.Community --exact --source winget `
        --accept-package-agreements --accept-source-agreements --disable-interactivity `
        --override "--add Microsoft.VisualStudio.Workload.NativeDesktop;includeRecommended --focusedUi --wait"
}

Write-Output "Upgrading packages"
winget upgrade --all --accept-package-agreements --accept-source-agreements --disable-interactivity

# ~/.local/bin を PATH に追加する
$LocalBin = Join-Path $HOME ".local\bin"
$UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
if (-not ($UserPath -split ";" | Where-Object { $_ -eq $LocalBin })) {
    [Environment]::SetEnvironmentVariable("Path", "$UserPath;$LocalBin", "User")
}
$env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")

Write-Output "Applying dotfiles"
chezmoi init --apply --source $RepoDir
