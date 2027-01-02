# パッケージ・配置のリファレンス

[インストール](../install.md) · [カスタマイズ](../configuration.md)

Nix の出力、OS 別のパッケージ管理、chezmoi の配置規則をまとめています。

<a id="inputs"></a>
## Flake の入力

実装：[flake.nix](../../flake.nix)、[flake.lock](../../flake.lock)。

| 項目 | 仕様 |
|---|---|
| Linux 用入力 | `nixpkgs`。flake に追従先、lock に解決済みリビジョンを記録 |
| Darwin 用入力 | `nixpkgs-darwin`。Darwin のパッケージ集合に使用 |
| 対象システム | `x86_64-linux`、`aarch64-linux`、`x86_64-darwin`、`aarch64-darwin` |
| パッケージ集合 | システムごとに適切な nixpkgs 入力を import |
| unfree | [許可リスト](../../packages/unfree.nix) に `lib.getName` が一致するものだけ許す |
| 出力の生成 | 共通の関数を各対象システムのパッケージ集合へ適用 |

lock の更新は入力の版を解決し直す操作。手書きのパッケージ選択を変更する操作ではない。
[更新処理の仕様](automation.md#updates) に続く。

`x86_64-darwin` は宣言に残っているが、現在の nixpkgs 26.11 は Intel Mac に非対応で評価できない。
Apple Silicon と同じ導入ができるものとして扱わない。

<a id="outputs"></a>
## Flake の出力

| 出力 | 構築元・構築方法 | 導入先・用途 |
|---|---|---|
| `packages.<system>.default` | `buildEnv` に common、fonts、shell-plugins を渡す | NixOS 以外のホストのユーザープロファイル |
| `packages.<system>.editor` | `callPackage ./packages/editor { }` | ホストの基本編集と、Linux 用編集層の提供 |
| `packages.<system>.lsp-*` | `packages/lsp.nix` の各 `buildEnv` | 必要な開発環境。default に含めない |
| `nixosConfigurations.<host>` | `lib.nixosSystem` | ホスト別のシステム |
| `formatter.<system>` | `nixfmt-tree` | Nix ファイルの整形 |
| `checks.<system>` | 書式・シェル・ワークフローと導入スクリプトの検査。特定システムでホスト構築を追加 | [検査の詳細](automation.md#checks) |

`default` の選択は [common.nix](../../packages/common.nix)、[fonts.nix](../../packages/fonts.nix)、[shell-plugins.nix](../../packages/shell-plugins.nix) にある。
編集出力の内容は [編集ラッパー](editor.md#wrapper)、言語別出力は [言語支援](editor.md#languages) を参照。

<a id="resources"></a>
## シェルプラグインとテーマの配置

実装：[shell-plugins.nix](../../packages/shell-plugins.nix)、[nix-share](../../home/.chezmoitemplates/nix-share)。

| 資源 | `share/dotfiles/` 以下の公開先 |
|---|---|
| pure | `zsh/pure` |
| zsh-completions | `zsh/completions` |
| zsh-autosuggestions | `zsh/autosuggestions` |
| fast-syntax-highlighting | `zsh/fast-syntax-highlighting` |
| tmux sensible / yank / power | `tmux/sensible`、`tmux/yank`、`tmux/power` |
| Alacritty のテーマ | `alacritty-themes` |

Nix の出力はこれらを元パッケージへリンクする。
chezmoi は NixOS なら `/run/current-system/sw/share/dotfiles`、その他ならホームの `.nix-profile/share/dotfiles` を設定へ埋め込む。
プラグインのソースや版を、テンプレートから直接取得する処理はない。

<a id="nixos"></a>
## NixOS のモジュール

| 定義 | 入力・作用 |
|---|---|
| flake の `hosts` | ホストごとのユーザー名と氏名。`mkHost` へ渡す |
| `mkHost` | ユーザーを `specialArgs`、ホスト名を `networking.hostName` へ渡す |
| [ホストの default.nix](../../nixos/hosts/workstation/default.nix) | hardware、base、desktop を import。ブート・配列・stateVersion を選ぶ |
| [hardware-configuration.nix](../../nixos/hosts/workstation/hardware-configuration.nix) | 生成されたファイルシステム、起動モジュール、CPU・プラットフォーム情報 |
| [base.nix](../../nixos/modules/base.nix) | Nix、unfree、GC・最適化、NetworkManager、ロケール、rootless Docker、ユーザー・zsh、共通道具・フォント |
| [desktop.nix](../../nixos/modules/desktop.nix) | GDM・GNOME、IBus/Mozc、入力ソース初期値、印刷、PipeWire、GUI アプリ |

base は common と shell-plugins を `environment.systemPackages` へ、fonts を `fonts.packages` へ追加する。
`/share/dotfiles` と `/share/zsh` をリンク対象にして、資源と補完を公開する。
zsh の OS 側補完とプロンプトは抑制し、個人設定へ任せる。
ユーザーは一般ユーザーとして作り、zsh と必要なグループを設定する。

Docker は rootless だけを有効にし、`DOCKER_HOST` をユーザーのソケットへ向ける。
GC とブート世代の保持は [整理の仕様](automation.md#cleanup) を参照。

<a id="platforms"></a>
## OS 側で管理するパッケージ

| 対象 | 選定元 | 境界 |
|---|---|---|
| Windows | [windows.winget](../../packages/windows.winget) | winget の構成形式。Unix と同じ版への固定は行わない |
| Debian 系 GUI | [debian-gui.txt](../../packages/debian-gui.txt) | 1 行 1 パッケージ。空行・コメントを除いて apt に渡す |
| Chrome の Debian 系導入 | [導入手順](../install.md#linux-gui) | 公式 amd64 の `.deb`。一覧ファイルの apt パッケージとは別 |
| PowerShell のプロンプト | [Windows 手順](../install.md#windows) | Gallery のモジュール。winget に含めない |
| macOS の GUI・システム | OS 側 | nix-darwin は未構成 |

OS パッケージ・bootstrap インストーラ・外部のリポジトリまで、flake の lock の保証を広げない。

ホストの AI ツールは OpenCode。Linux は Nix、Windows は winget の Anomaly.OpenCode で導入する。
ホストのユーザー権限で実行するため、[利用時の注意](../security.md#opencode) を確認してください。

<a id="placement"></a>
## chezmoi の配置規則

配置元は [.chezmoiroot](../../.chezmoiroot) が指定する `home/` です。
パッケージ定義、NixOS モジュール、文書はホームへコピーしません。

| ソース | 配置先 |
|---|---|
| `home/dot_gitconfig.tmpl` | `~/.gitconfig` |
| `home/dot_profile`、`dot_bash_profile`、`dot_bashrc`、`dot_zshenv` | ホーム直下の対応するドットファイル |
| `home/dot_local/` | `~/.local/`。内部の `dot_*` も変換 |
| `home/dot_tmux.conf.tmpl` | `~/.tmux.conf` |
| `home/dot_config/alacritty/`、`lsd/`、`fontconfig/` | `~/.config/` の対応ディレクトリ |
| `home/dot_config/mozc/ibus_config.textproto` | Linux の `~/.config/mozc/ibus_config.textproto` |
| `home/dot_config/symlink_nvim.tmpl` | クローン内の `nvim/` を指す `~/.config/nvim` のリンク |
| `home/dot_icons/` | Linux の `~/.icons/` |
| `home/Documents/PowerShell/` または `home/OneDrive/Documents/PowerShell/` | 対応する Windows の Documents 配下 |

`dot_` は先頭の `.`、`.tmpl` はテンプレート、`symlink_` はリンク属性として扱います。
Neovim のリンク先を編集するとリポジトリも直接変わります。
ロックの更新も同様で、実行ファイルを切り替える前に新しい設定が見える場合があります。

<a id="templates"></a>
### テンプレートの入力

| 入力 | 用途 |
|---|---|
| `.chezmoi.os` | Windows・Darwin・Linux の分岐 |
| `.chezmoi.osRelease.id` | Linux 内での NixOS の識別 |
| `.chezmoi.homeDir` | ホームディレクトリに依存するパス |
| `.chezmoi.sourceDir` | 配置元 `home/` を基準にしたクローン内の参照 |
| `documentsDir` | Windows の PowerShell 配置先 |

[.chezmoitemplates/](../../home/.chezmoitemplates/) は他のテンプレートから参照する共通部品です。
通常ファイルとして配置されるものではありません。

<a id="initialization"></a>
### chezmoi 自身の設定

[.chezmoi.toml.tmpl](../../home/.chezmoi.toml.tmpl) は `chezmoi init` 時に評価されます。
編集は `nvim`、マージは `nvim -d` に Destination・Source・Target を渡し、
差分表示のページャは `delta` に設定します。
Windows では Documents の検出結果も保存します。

<a id="filters"></a>
### OS 別の除外

実装は [.chezmoiignore](../../home/.chezmoiignore) です。
除外は配置を制御するもので、すでにあるファイルをすべて削除するものではありません。

| 対象 | 配置しないもの |
|---|---|
| Windows | `.tmux.conf`、`.local/`、`.config/`、`.icons/`、Unix のホーム直下シェル設定 |
| Unix | Windows 用 Documents/PowerShell と OneDrive 側 |
| NixOS | ユーザーの `.config/fontconfig/` |
| macOS | `.config/fontconfig/`、`.config/mozc/`、`.icons/` |

<a id="windows"></a>
### Windows の Documents

`chezmoi init` は `powershell.exe` をプロファイルなし・非対話で起動し、
`MyDocuments` と `UserProfile` を取得します。
Documents がホーム配下なら相対パスへ変換し、区切りを `/` にします。

対応する配置先は `Documents` と `OneDrive/Documents` です。
通常側と OneDrive 側のうち、一方だけを配置します。
未対応の場所ではエラーを出します。Documents の場所を後から変えた場合は、
過去の検出結果が自動で変わらないため、`chezmoi init` を再実行してください。
