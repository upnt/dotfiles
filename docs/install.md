# インストール

[README](../README.md) / インストール

このリポジトリでは、パッケージの導入と設定ファイルの配置を別々に行います。
chezmoi は設定を配置するだけで、パッケージのインストールは行いません。

Git の氏名・メールアドレスなどは個人用です。他の人が使う場合は、適用前に
[設定ファイル](configuration.md#files)を確認してください。
以下はリポジトリを `~/.local/share/chezmoi` に置く場合の手順です。

- [NixOS](#nixos)
- [その他の Linux](#linux)
- [macOS](#macos)
- [Windows](#windows)

<a id="nixos"></a>
## NixOS

インストーラでユーザーを作成してから、リポジトリを取得します。
Git がない場合は、一時シェルを使えます。

```sh
mkdir -p ~/.local/share
nix-shell -p git --run "git clone https://github.com/upnt/dotfiles ~/.local/share/chezmoi"
cd ~/.local/share/chezmoi
```

新しいマシンには専用のホスト設定が必要です。以下は `my-pc` という名前で追加する例です。
`hostname` の値を使うホスト名に変更してください。
同じマシンの設定がすでに登録されている場合、この追加作業は不要です。

```sh
hostname=my-pc
mkdir "nixos/hosts/$hostname"
cp /etc/nixos/hardware-configuration.nix "nixos/hosts/$hostname/"
cp nixos/hosts/workstation/default.nix "nixos/hosts/$hostname/"
```

コピーした `default.nix` の起動方式とキーボード配列を確認し、`stateVersion` は
インストール時の `/etc/nixos/configuration.nix` に合わせます。
`flake.nix` の `hosts` には、インストーラで作ったユーザーの情報を追加します。

```nix
my-pc.user = {
  name = "your-user-name";
  fullName = "...";
};
```

`my-pc` と `your-user-name` は実際の値に置き換えてください。
ホストのファイルを Git の追跡対象にしてから、システムと個人設定を適用します。

```sh
git add "nixos/hosts/$hostname"
nixos-rebuild switch --sudo --flake ".#$hostname" --option experimental-features "nix-command flakes"
chezmoi init --apply --source ~/.local/share/chezmoi
gh auth login
```

新しいホスト設定はコミットしてください。Docker は rootless 構成で導入されます。
ディスク暗号化は、この設定の適用とは別に準備します。[暗号化について](security.md#disk)も確認してください。

<a id="linux"></a>
## その他の Linux

まず OS 側で curl、Git、xz、zsh を用意します。Debian 系では次のように導入します。
他のディストリビューションでは、それぞれのパッケージマネージャを使ってください。

```sh
sudo apt-get install -y ca-certificates curl git xz-utils zsh
sudo chsh -s /usr/bin/zsh "$USER"
mkdir -p ~/.local/share
git clone https://github.com/upnt/dotfiles ~/.local/share/chezmoi
sh ~/.local/share/chezmoi/scripts/install-nix.sh --daemon
```

systemd を使わない環境では `--daemon` の代わりに `--no-daemon` を指定します。
Nix の導入スクリプトは、固定した版とチェックサムを検証してから実行します。

新しいシェルを開き、`nix` が使える状態でパッケージと設定を導入します。

```sh
nix --extra-experimental-features "nix-command flakes" profile add ~/.local/share/chezmoi
chezmoi init --apply --source ~/.local/share/chezmoi
gh auth login
```

Docker や日本語入力は、この手順では導入しません。必要に応じて OS 側で用意してください。

<a id="linux-gui"></a>
### Debian / Ubuntu の GUI アプリ

Alacritty は apt から導入します。設定が新しいキーを使っているため、Debian 13 / Ubuntu 26.04 以降が対象です。
Chrome の導入スクリプトは amd64 向けで、更新タイマーに systemd を使います。

```sh
sudo apt-get install -y $(grep -vE '^\s*(#|$)' ~/.local/share/chezmoi/packages/debian-gui.txt)
sh ~/.local/share/chezmoi/scripts/install-chrome-debian.sh
```

Chrome は Google 公式の `.deb` から導入され、その後は公式 apt リポジトリから更新されます。
スクリプトは unattended-upgrades と日次タイマーも設定します。
Google の同じ origin 条件に一致する他のパッケージがあれば、それらも自動更新の対象になります。
既存の自動更新設定とブラックリストは維持するため、実際の対象を確認してください。

```sh
apt-cache policy google-chrome-stable
sudo unattended-upgrade --dry-run --debug
systemctl list-timers apt-daily.timer apt-daily-upgrade.timer
```

Chrome の更新を反映するには、ブラウザの再起動が必要です。

<a id="macos"></a>
## macOS

Apple Silicon が対象です。Intel Mac は現在の nixpkgs 26.11 が非対応のため、この構成をそのまま導入できません。
Git を使えるよう Command Line Tools を導入してから実行してください。

```sh
mkdir -p ~/.local/share
git clone https://github.com/upnt/dotfiles ~/.local/share/chezmoi
sh ~/.local/share/chezmoi/scripts/install-nix.sh --daemon
```

新しいシェルを開き、パッケージと設定を導入します。

```sh
nix --extra-experimental-features "nix-command flakes" profile add ~/.local/share/chezmoi
chezmoi init --apply --source ~/.local/share/chezmoi
gh auth login
```

<a id="macos-fonts"></a>
### フォント

macOS は Nix プロファイルのフォントを自動では参照しません。初回とフォントの変更時にコピーします。

```sh
mkdir -p ~/Library/Fonts/nix
find -L ~/.nix-profile/share/fonts -type f \( -name '*.ttf' -o -name '*.otf' \) -exec cp -f {} ~/Library/Fonts/nix/ \;
```

GUI アプリと Docker は別途導入してください。nix-darwin によるシステム管理は行っていません。

<a id="windows"></a>
## Windows

通常の PowerShell から Git と chezmoi を導入します。必要な権限昇格は winget が要求します。

```powershell
winget install --id Git.Git -e -s winget
winget install --id twpayne.chezmoi -e -s winget
```

Git と chezmoi が PATH に反映されない場合は、端末を開き直してください。
次にリポジトリを取得し、パッケージを導入してから設定を適用します。

```powershell
chezmoi init upnt
winget configure -f "$HOME\.local\share\chezmoi\packages\windows.winget" --accept-configuration-agreements
chezmoi apply
```

新しく導入された PowerShell 7 を開いて使います。
プロンプトの pure-pwsh は PowerShell Gallery から別途導入します。

```powershell
Install-Module pure-pwsh
```

PowerShell プロファイルの配置先は、通常の Documents または OneDrive 管理下の Documents です。
chezmoi が初期化時に判定します。場所を変更した場合は `chezmoi init` をやり直してください。

Neovim 本体は導入しますが、このリポジトリの Neovim 設定は Windows へ配置しません。
Docker Desktop や、この winget 定義にないアプリは別途管理してください。

## 導入後

新しい端末で `nvim` や `tm` が使えることを確認してください。
Neovim の初回起動には、プラグインと構文解析用パーサの取得で通信が発生します。
Unix の GitHub 認証は `gh auth login` で行います。Windows の Git には同じ credential helper を設定しません。

- [使い方](usage.md)
- [カスタマイズ](configuration.md)
- [更新と復旧](updating.md)
