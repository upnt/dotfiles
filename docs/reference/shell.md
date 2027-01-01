# シェル初期化の仕様

[シェル起動の説明へ戻る](../host.md#shell)

同じ変数でも、どの起動経路で設定されるかによって見える範囲が変わる。
値を調べるなら [共通環境](#environment)、実行順は [bash](#bash)・[zsh](#zsh)、Windows は [PowerShell](#powershell) へ。

<a id="environment"></a>
## 共通の環境変数

実装：[env.sh](../../home/dot_local/env.sh)。

| 対象 | 設定・条件 |
|---|---|
| Nix 初期化 | `~/.nix-profile/etc/profile.d/nix.sh` が存在すれば source |
| PATH | `~/.local/bin` がまだ含まれなければ先頭へ追加し export |
| EDITOR | `nvim` |
| LESS | `-g -i -M -R -S -W -z-4 -x4` |
| GCC_COLORS | 診断カテゴリごとの色を指定 |
| FZF_DEFAULT_OPTS | `--style full` |
| FZF_TMUX_OPTS | `-p 90%` |

このファイルは POSIX sh で書き、bash / zsh のログイン設定から読む。
複数ユーザー版 Nix や NixOS の OS 側初期化を置き換えるものではない。
ローカルの追加設定はこの読み込み後に実行するので、必要ならマシン固有の値を上書きできる。

<a id="bash"></a>
## bash の処理順と条件

| ファイル | 呼ばれる条件・処理 |
|---|---|
| [dot_bash_profile](../../home/dot_bash_profile) | ログイン時。`~/.profile` を読む |
| [dot_profile](../../home/dot_profile) | `BDOTDIR=~/.local/bash` を export して実体の `.profile` を読む |
| [bash/dot_profile](../../home/dot_local/bash/dot_profile) | 共通 env、存在すればローカル `.profile` を読む。bash なら `BDOTDIR/.bashrc` を読む |
| [dot_bashrc](../../home/dot_bashrc) | 非ログイン対話の入口。BDOTDIR を設定して実体へ進む |
| [bash/dot_bashrc](../../home/dot_local/bash/dot_bashrc) | 非対話なら return。対話時だけ下記を設定 |

対話処理の順序：

1. 履歴の追記、重複・空白行の扱い、履歴サイズを設定。
2. ウィンドウサイズ更新、利用可能な lesspipe、chroot 表示、端末に応じたプロンプトを設定。
3. 利用可能な OS の bash-completion を読み込む。
4. fzf が存在すれば `fzf --bash` の生成内容を評価する。
5. [共通エイリアス](../../home/dot_local/aliases.sh) を読む。

ローカル入口は `~/.local/bash_local/.profile`。bash 専用の対話ローカルファイルを別に読む処理はない。

<a id="zsh"></a>
## zsh の処理順と条件

| ファイル | 呼ばれる条件・処理 |
|---|---|
| [dot_zshenv](../../home/dot_zshenv) | `skip_global_compinit` を設定し、ZDOTDIR を変えて実体の `.zshenv` を読む |
| [zsh/dot_zshenv](../../home/dot_local/zsh/dot_zshenv) | 存在すれば `zsh_local/.zshenv` を読む |
| [zsh/dot_zprofile](../../home/dot_local/zsh/dot_zprofile) | ログイン時。PATH 配列を一意化し、sh のモードで共通 env、その後ローカル `.zprofile` を読む |
| [zsh/dot_zshrc.tmpl](../../home/dot_local/zsh/dot_zshrc.tmpl) | 対話時。補完・操作・表示を設定し、最後にローカル `.zshrc` |

対話処理の順序：

1. emacs の入力キーと履歴の保存・共有方針を設定。
2. テンプレートで決めたプラグイン資源パスを確認。存在しなければプラグイン読み込みを省略。
3. NIX_PROFILES の各パスの補完を `fpath` へ加える。プラグインがあれば補完と pure も追加。
4. [補完初期化](#completion) と補完の表示・マッチング方針を設定。
5. fzf があれば `fzf --zsh` を読み込む。
6. プラグインがあれば pure、autosuggestions、fast-syntax-highlighting の順に読む。
7. 共通エイリアス、その後ローカル `.zshrc` を読む。

ローカルの実体は `~/.local/zsh_local/` 以下。ZDOTDIR 自体を変更するローカル設定は、その後の読み込み経路も変えるので注意する。

<a id="completion"></a>
## 補完の探索順とキャッシュ

`fpath` は重複を除く。
NIX_PROFILES を低優先から順に処理し、各パスを前方へ加えるため、後から処理する高優先のプロファイルが前になる。
利用するディレクトリは `share/zsh/site-functions` と `share/zsh/vendor-completions`。
プラグインの補完と pure も前方へ加える。

| 状態 | 初期化 |
|---|---|
| 24 時間未満の補完ダンプあり | `compinit -C -d "$ZDOTDIR/.zcompdump"` |
| それ以外 | 通常の `compinit -d` |

NixOS では OS 側の補完・プロンプトを [base.nix](../../nixos/modules/base.nix) で抑制する。
入口の `skip_global_compinit` は対応する OS 側処理の抑制用で、あらゆる OS の設定を無効化する保証ではない。

<a id="powershell"></a>
## PowerShell のプロファイル

実装：[profile.ps1](../../home/.chezmoitemplates/pwsh/profile.ps1)、[powershell.config.json](../../home/.chezmoitemplates/pwsh/powershell.config.json)。
配置条件は [配置仕様](placement.md#windows)。

| 項目 | 内容 |
|---|---|
| `ll` / `lt` | `lsd -l` / `lsd --tree --depth 2` へ引数を渡す |
| `tm` | ghq のフルパスを fzf で選び、選べた場合だけ Set-Location |
| Tab | MenuComplete |
| Ctrl+j / Ctrl+k | HistorySearchForward / HistorySearchBackward |
| FZF_DEFAULT_OPTS | `--style full` |
| chezmoi 補完 | コマンドがあれば生成内容を評価 |
| プロンプト | pure-pwsh を Import-Module。未導入は無言で扱い、自動導入しない |
| 実行ポリシー | `Microsoft.PowerShell:ExecutionPolicy` に `RemoteSigned` |

標準の ls・cat 等は個人設定で再定義しない。
