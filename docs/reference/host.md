# 表示・セッション・Git の仕様

[普段の操作へ戻る](../host.md)

表示設定は [端末](#terminal)、作業の切り替えは [tmux と tm](#sessions)、認証や置き場所は [Git](#git) に分かれている。
コピーの問題を調べる場合は [クリップボード](#clipboard) へ。

<a id="terminal"></a>
## 端末とフォント

実装：[Alacritty](../../home/dot_config/alacritty/alacritty.toml.tmpl)、[fonts.nix](../../packages/fonts.nix)。

| 項目 | 内容 |
|---|---|
| テーマ | nix-share の `alacritty-themes/monokai_pro.toml` を import |
| シェル | `/usr/bin/env` に `zsh -l` を渡す |
| TERM | `xterm-256color` |
| フォント | UDEV Gothic 35NFLG。通常・太字・斜体・太字斜体を指定 |
| ウィンドウ | 透過度を指定。Darwin だけ装飾を Transparent にする |
| フォント公開 | NixOS は fonts.packages、その他の Linux はユーザー fontconfig、macOS は手動コピー |
| アイコン | [Alacritty.svg](../../home/dot_icons/Alacritty.svg) を Linux 向けに配置 |

サイズや透過度などの調整値はテンプレートの該当項目で変更する。
導入するフォントと、アプリが要求する family / style は別なので、入れ替え時は両方を揃える。

<a id="display"></a>
## 一覧表示

[lsd/config.yaml](../../home/dot_config/lsd/config.yaml) が列、色の使用、日付、リンク、ソート、所有者表示等を設定する。
[colors.yaml](../../home/dot_config/lsd/colors.yaml) がユーザー、権限、日付、サイズ、Git 状態等の色を定義する。
一覧・ツリー用の別名は [シェル仕様](shell.md#powershell) および [aliases.sh](../../home/dot_local/aliases.sh)。
色番号や表示幅の調整は設定本体で行う。

<a id="sessions"></a>
## tmux とリポジトリ選択

実装：[tmux テンプレート](../../home/dot_tmux.conf.tmpl)、[tm.sh](../../packages/tm/tm.sh)、[tm の Nix 定義](../../packages/tm/default.nix)。

| 対象 | 動作 |
|---|---|
| マウス・コピー操作 | マウスを有効、コピーモードは vi |
| 新しいウィンドウ・分割 | 現在のペインの作業場所を引き継ぐ |
| ペイン移動 | prefix 後の h / j / k / l |
| リポジトリ選択 | prefix 後の g から `tm` をポップアップ起動 |
| シェル | `$SHELL` を非ログイン起動 |
| 端末 | `tmux-256color` と RGB 対応の設定 |
| ステータス | 上部。power テーマを設定 |
| プラグイン | Nix 資源の sensible、yank、power を run-shell |

`tm` の処理：

1. `ghq list --full-path` を fzf へ渡す。プレビューは `ls -A`。キャンセル時は正常終了。
2. tmux のセッション一覧から `session_path` が選択パスと一致するものを探す。
3. なければ末尾のディレクトリ名をセッション名にし、`.` と `:` を `_` へ変換する。
4. 名前が既存なら親ディレクトリ名を加えて変換し、選択パスで新規セッションを作る。
5. TMUX があれば switch-client、なければ attach-session。ターゲットは完全一致指定。

パッケージは `writeShellApplication` で coreutils、fzf、ghq、tmux を実行時依存として与え、shellcheck を実行する。
任意の深さの名前衝突や、同時起動の競合を完全に解決する一般的なセッション管理機構ではない。
Windows の `tm` は [別実装](shell.md#powershell)。

<a id="clipboard"></a>
## コピー先とコマンドの選択

| 条件 | 指定する copy-command |
|---|---|
| Darwin | `pbcopy` |
| Linux、WAYLAND_DISPLAY がある | `wl-copy --primary` |
| Linux、それ以外 | `xsel -i` |

tmux の `set-clipboard` は off。
Linux の対象は PRIMARY。通常のクリップボードと同一とは限らない。
tmux-yank も読み込むため、実際のコピー操作ではプラグインの割り当てを含む最終設定を確認する。
コンテナへの受け渡しは [接続仕様](project.md#state) の確認対象。

<a id="git"></a>
## Git と ghq

実装：[dot_gitconfig.tmpl](../../home/dot_gitconfig.tmpl)。

| 項目 | 内容 |
|---|---|
| ユーザー | 個人の name と email |
| core.editor / core.pager | `nvim` / `delta` |
| 初期ブランチ | `main` |
| ghq | ルートと省略時のユーザーを設定 |
| diff.tool | `nvimdiff` |
| difftool.prompt | 無効 |
| pull.rebase | 無効 |
| 対話的差分 | delta の color-only / interactive を使用 |
| delta | 移動、左右表示、行番号、装飾用の feature を設定 |
| Unix の GitHub / gist 認証 | helper を空にしてから `gh auth git-credential` を指定 |
| Windows の認証 | 上記 helper のブロックを配置しない |

個人情報・ghq の場所・delta の色や装飾値はテンプレート内の対応セクションで変更する。
この設定は認証情報自体を保存せず、gh 等の認証手段へ接続する。
