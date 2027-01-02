# カスタマイズ

[README](../README.md) / カスタマイズ

普段の設定は `home/`、Neovim は `nvim/`、導入するパッケージは `packages/` にあります。
ファイルを編集した後、設定だけなら chezmoi、パッケージを変えたなら Nix や winget で適用します。

<a id="edit"></a>
## 設定を編集する

例えば Git の設定を変更するには、次のようにします。

```sh
chezmoi edit ~/.gitconfig
chezmoi diff
chezmoi apply
```

`chezmoi edit` は、配置済みのファイルではなくリポジトリ側のソースを開きます。
変更を確認して `apply` すると、ホームの設定へ反映されます。
端末やシェルの設定は、適用後に新しい端末で確認してください。

リポジトリのファイルを直接編集しても構いません。
`home/` 内の `dot_` は配置時に `.` へ変わり、`.tmpl` は OS やパスに応じて展開されます。
変換規則と OS 別の除外条件は [配置のリファレンス](reference/packages.md#placement) にあります。

<a id="files"></a>
## よく変更するファイル

| 変更したいもの | 編集するファイル |
|---|---|
| Git の名前・メールアドレス、ghq の保存先、delta | [home/dot_gitconfig.tmpl](../home/dot_gitconfig.tmpl) |
| Unix の環境変数と PATH | [home/dot_local/env.sh](../home/dot_local/env.sh) |
| zsh のプロンプト・補完 | [home/dot_local/zsh/dot_zshrc.tmpl](../home/dot_local/zsh/dot_zshrc.tmpl) |
| Unix の `ll`・`lt` | [home/dot_local/aliases.sh](../home/dot_local/aliases.sh) |
| PowerShell のキー・関数 | [home/.chezmoitemplates/pwsh/profile.ps1](../home/.chezmoitemplates/pwsh/profile.ps1) |
| tmux のキー・表示 | [home/dot_tmux.conf.tmpl](../home/dot_tmux.conf.tmpl) |
| Alacritty の色・フォント・文字サイズ | [home/dot_config/alacritty/alacritty.toml.tmpl](../home/dot_config/alacritty/alacritty.toml.tmpl) |
| lsd の列・並び順・色 | [home/dot_config/lsd/](../home/dot_config/lsd/) |
| Neovim のキー・見た目・プラグイン | [nvim/init.lua](../nvim/init.lua) |
| 言語サーバーの起動・解析条件 | [nvim/lsp/](../nvim/lsp/) |
| Mozc の起動時の入力モード | [home/dot_config/mozc/ibus_config.textproto](../home/dot_config/mozc/ibus_config.textproto) |

PowerShell の通常の Documents と OneDrive 側は、共通テンプレートを参照しています。
両方のプロファイルを別々に編集する必要はありません。

<a id="nvim"></a>
## Neovim の設定

Unix の `~/.config/nvim` は、このクローンの `nvim/` へのリンクです。
このディレクトリだけは、配置済みのファイルを編集するとリポジトリも直接変わります。
キーや色を変えた後は、新しい Neovim を開いて確認してください。

プラグインを追加・削除するときは、`init.lua` の宣言と `nvim-pack-lock.json` を揃えます。
既存プラグインの版を更新する操作は [依存の更新](updating.md#locks) を参照してください。

言語支援を追加する場合は、`nvim/lsp/` の設定と `init.lua` の有効化候補を変更します。
Nix のサーバー出力を追加するなら `packages/lsp.nix` も変更します。
サーバー本体の導入は別途必要です。プロジェクトに合う版や依存を用意したうえで接続を確認してください。

<a id="local"></a>
## マシン固有のシェル設定

共有したくないパスや環境変数は、次のローカルファイルへ書けます。
これらの内容はこのリポジトリでは管理しません。

- zsh：`~/.local/zsh_local/.zshenv`、`.zprofile`、`.zshrc`
- bash：`~/.local/bash_local/.profile`

存在するファイルだけを読み込みます。zsh の対話設定はローカルの `.zshrc` を最後に読むので、
マシン固有の設定を追加できます。bash には対話用のローカル `.bashrc` を読む処理はありません。
詳細は [シェルのリファレンス](reference/shell.md) を参照してください。
鍵やトークンは、共有するテンプレートへ書かないでください。

<a id="fonts"></a>
## フォント

フォントを変更するときは、[packages/fonts.nix](../packages/fonts.nix) と
Alacritty の `family`・`style` を揃えます。
NixOS はシステムのフォント設定、その他の Linux はユーザーの fontconfig から公開します。
macOS ではパッケージ適用後に [フォントをコピー](install.md#macos-fonts)してください。

<a id="packages"></a>
## パッケージを追加する

| 対象 | 定義 |
|---|---|
| Unix の共通 CLI | [packages/common.nix](../packages/common.nix) |
| フォント | [packages/fonts.nix](../packages/fonts.nix) |
| zsh・tmux のプラグインと端末テーマ | [packages/shell-plugins.nix](../packages/shell-plugins.nix) |
| Windows | [packages/windows.winget](../packages/windows.winget) |
| Debian 系の GUI | [packages/debian-gui.txt](../packages/debian-gui.txt) |
| NixOS の GUI | [nixos/modules/desktop.nix](../nixos/modules/desktop.nix) |

Nix の unfree パッケージを追加する場合は、[packages/unfree.nix](../packages/unfree.nix) の許可リストも更新します。
言語のランタイムやビルド依存は、共通 CLI ではなくプロジェクト側で管理します。

新しい Nix ファイルは Git の追跡対象にしてから検証します。
共通パッケージを変更した場合のビルド例は次のとおりです。

```sh
nix fmt
nix build .#default
```

ビルド後も、現在のプロファイルやシステムはまだ切り替わっていません。
使う OS に合わせて [マシンへの適用](updating.md#apply) を行ってください。

<a id="input"></a>
## 日本語入力

Linux の IBus/Mozc は `active_on_launch: true` でひらがな入力から起動します。
`layout: "default"` は OS 側の配列を引き継ぐ指定です。
変更後は `chezmoi apply` で適用し、ログアウト・ログインして確認してください。

Mozc の GUI 設定で使う `config1.db` とユーザー辞書は管理していません。
古い `~/.mozc/` がある場合は、Mozc がそちらの設定を優先するため、実際の設定先を確認してください。
macOS / Windows には、この IBus 用設定を配置しません。

<a id="nixos"></a>
## NixOS のシステム設定

共通の OS 設定は `nixos/modules/base.nix`、GNOME・入力・音声・GUI アプリは `desktop.nix` にあります。
マシンごとの設定は `nixos/hosts/<hostname>/` に置きます。
ハードウェア設定は別マシンへ流用せず、`stateVersion` はリリース更新のたびに上げないでください。

現在の workstation は英国配列（`gb`）です。物理キーボードの配列を変える場合は、
ホストの `services.xserver.xkb` と `console.keyMap` を確認してください。

### ログイン画面と電源設定

ログイン画面は GDM です。例えば次の設定を追加できます。

| 項目 | 設定先 |
|---|---|
| 案内・警告メッセージ | `services.displayManager.gdm.banner` |
| ユーザー一覧の非表示 | `programs.dconf.profiles.gdm` の login-screen 設定 |
| ログイン待機中の自動スリープ | `services.displayManager.gdm.autoSuspend` |
| 自動ログイン | `services.displayManager.autoLogin`。通常は無効を推奨 |
| 入力ソース・アクセシビリティ | GDM 専用の dconf プロファイル |

現在は GDM の有効化以外を明示的にはカスタマイズしていません。
ログイン画面、ログイン後のロック画面、デスクトップはそれぞれ別の設定です。
背景などの変更方法には GNOME の版による制約があります。
画面消灯、ログイン後の自動スリープ、電源ボタン、画面配置、明るさは、この dotfiles では設定していません。
