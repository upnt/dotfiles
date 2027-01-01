# 設定配置の仕様

[設定がホームへ届く仕組み](../environment.md#placement)

chezmoi がどのソースを読み、どこへ配置するかを確認するページ。
通常の配置は [パス変換](#paths)、例外となるエディタは [リンク配置](#nvim)、Windows は [Documents の判定](#windows) へ。

<a id="paths"></a>
## ソースと配置先の対応

| ソース | 配置先 |
|---|---|
| `home/dot_gitconfig.tmpl` | `~/.gitconfig` |
| `home/dot_profile` / `dot_bash_profile` / `dot_bashrc` / `dot_zshenv` | 対応するホーム直下のドットファイル |
| `home/dot_local/` | `~/.local/`。内部の `dot_*` も変換 |
| `home/dot_tmux.conf.tmpl` | `~/.tmux.conf` |
| `home/dot_config/alacritty/` / `lsd/` / `fontconfig/` | `~/.config/` の対応ディレクトリ |
| `home/dot_config/mozc/ibus_config.textproto` | Linux の `~/.config/mozc/ibus_config.textproto` |
| `home/dot_config/symlink_nvim.tmpl` | `~/.config/nvim` というリンク |
| `home/dot_icons/` | `~/.icons/` |
| `home/Documents/PowerShell/` | ホーム配下の対応する Documents |
| `home/OneDrive/Documents/PowerShell/` | ホーム配下の対応する OneDrive/Documents |

配置元は [.chezmoiroot](../../.chezmoiroot) の `home`。
`.tmpl` は評価後に外し、`dot_` は先頭の `.`、`symlink_` はリンク属性として扱う。
パッケージ定義、NixOS モジュール、文書はこの配置元の外にある。

<a id="templates"></a>
## テンプレートへ何を渡す？

| 入力 | 使用例 |
|---|---|
| `.chezmoi.os` | Windows / Darwin / Linux の分岐 |
| `.chezmoi.osRelease.id` | Linux 内で NixOS を識別 |
| `.chezmoi.homeDir` | ユーザーのホームに依存するパス |
| `.chezmoi.sourceDir` | 配置元 home/ を基準に、クローン内の別ディレクトリを参照 |
| `documentsDir` | Windows の PowerShell 配置先を選ぶローカルデータ |

[共通テンプレート](../../home/.chezmoitemplates/) は配置先を持つ通常ファイルではなく、他の `.tmpl` から参照する内容。
Nix 資源の場所は [nix-share](../../home/.chezmoitemplates/nix-share)、PowerShell の内容は [pwsh/](../../home/.chezmoitemplates/pwsh/) に集める。

<a id="initialization"></a>
## 初期化で作る chezmoi 自身の設定

実装：[.chezmoi.toml.tmpl](../../home/.chezmoi.toml.tmpl)。

| 項目 | 設定内容 |
|---|---|
| 編集 | `nvim` |
| マージ | `nvim -d` に Destination、Source、Target を渡す |
| 差分表示 | chezmoi の差分を `delta` で表示 |
| Windows のデータ | PowerShell で取得した Documents の場所を `documentsDir` に保存 |

これは init 時の処理。後から Documents の場所が変わった場合、過去に検出した値が自動で変わるわけではない。

<a id="filters"></a>
## 配置しない条件

実装：[.chezmoiignore](../../home/.chezmoiignore)。

| 条件 | 除外 |
|---|---|
| Windows | `.tmux.conf`、`.local/`、`.config/`、`.icons/`、Unix のホーム直下シェル設定 |
| Windows、通常の Documents | OneDrive 側 |
| Windows、OneDrive/Documents | 通常の Documents/PowerShell 側 |
| Windows、未対応の Documents | 明示的なエラー |
| Unix | Windows 用 Documents/PowerShell と OneDrive 側 |
| NixOS | ユーザーの `.config/fontconfig/` |
| Darwin | `.config/fontconfig/`、`.config/mozc/` と `.icons/` |

除外は配置の制御。パッケージ導入や、すでにある OS の設定の全削除を意味しない。

<a id="nvim"></a>
## Neovim のリンク配置

実装：[symlink_nvim.tmpl](../../home/dot_config/symlink_nvim.tmpl)。

| 項目 | 仕様 |
|---|---|
| リンク先 | 配置元 home/ の親にある `nvim/` |
| 利用するパス | Unix の `~/.config/nvim` |
| Windows | `.config/` が除外されるため配置しない |
| 編集の作用 | リンク越しにクローンの設定を直接変更する |
| lock 更新の作用 | クローン内の `nvim-pack-lock.json` が変わる |
| ソース更新の作用 | 新しい設定が、実行ファイルの更新より先に見えることがある |

設定の取得・配置と実行ファイルの切り替えは一括ではない。
[適用手順](../../SETUP.md#apply) ではその順序に注意する。

<a id="windows"></a>
## Windows の Documents 判定

初期化は `powershell.exe` をプロファイルなし・非対話で起動し、`MyDocuments` と `UserProfile` を取得する。
Documents がホーム配下なら相対パスに変換し、区切りを `/` にする。それ以外は取得した場所を保持する。
配置側は `Documents` または `OneDrive/Documents` を扱い、未対応の場所にはエラーで気付けるようにする。

プロファイルと JSON は [通常側](../../home/Documents/PowerShell/) と [OneDrive 側](../../home/OneDrive/Documents/PowerShell/) のテンプレートから、共通内容を参照する。
手動でどちらか片方へ設定内容を複製する仕組みではない。
