# ホストの操作環境

[ホーム](../README.md) · [構成](../CONFIGURATION.md)

Unix では端末からシェルを開き、リポジトリを選んで作業する。
日常の操作はマシン側にあるので、プロジェクトの開発環境へ入らずともファイル操作や基本編集ができる。
Windows は [PowerShell で同じ目的の操作を用意する](#powershell)。

<a id="shell"></a>
## 端末からシェルの設定を読み込む

Alacritty は zsh をログインシェルとして開く。
そこで PATH などの環境変数を用意し、補完・プロンプト・キー操作を読み込む。
環境変数の共通部分は [env.sh](../home/dot_local/env.sh)、対話中の操作は [zsh の設定](../home/dot_local/zsh/dot_zshrc.tmpl) にある。

共通の環境変数を変えたら [設定を適用](../SETUP.md#edit-config) し、新しいログインシェルで確認する。
すでに動いているシェルや tmux サーバーの環境は、自動では変わらない。

<details>
<summary>ログインシェルと対話シェルの違い</summary>

ログイン時の設定は、PATH やエディタの選択など、子プロセスへ引き継ぐ環境を用意する。
対話設定は、入力する人のためのキー操作・補完・プロンプトを用意する。

同じシェルが両方を行う場合もある。
tmux 内のシェルのように、すでにある環境を引き継いで対話設定だけを読む場合もある。
必要な値が見つからないときは、設定値だけでなく起動の経路も確認する。

</details>

共通設定は、必要なら単一ユーザー版 Nix の初期化を読み、`~/.local/bin` を PATH に追加する。
マシン固有の追加設定は `bash_local` / `zsh_local` に分ける。
詳しい読み込み順は [zsh](#zsh) または [bash](#bash) で確認できる。
変数ごとの値と条件は [共通環境の仕様](reference/shell.md#environment) にある。

<a id="interactive"></a>
## プロンプト・補完・入力操作

zsh の対話設定は [dot_zshrc.tmpl](../home/dot_local/zsh/dot_zshrc.tmpl)。
Nix の補完関数を読み、fzf の検索キー、pure のプロンプト、入力候補・構文表示を有効にする。
補完やプロンプトの道具そのものは [シェルプラグインのパッケージ](environment.md#packages) から供給する。

設定の変更だけならテンプレートを編集して適用し、対話シェルを開き直す。
プラグイン自体を替えるなら、設定に加えてパッケージの変更も必要になる。
[パッケージを変更する手順](../SETUP.md#edit-tools) へ進める。

一覧・ツリー表示の別名は [aliases.sh](../home/dot_local/aliases.sh) にある。
`ls` などの標準コマンドは置き換えず、`ll`・`lt` を足す。
その [表示方法は lsd 側](#appearance) で変える。

<details>
<summary>補完の初期化やキャッシュはどうなっている？</summary>

Nix プロファイルとプラグインの補完関数を `fpath` へ加えてから `compinit` を行う。
補完ダンプの鮮度で再生成を判断する。
OS 側の補完初期化を抑制する設定もあり、個人設定と二重に初期化しないようにしている。
NixOS 側の分担は [base.nix](../nixos/modules/base.nix) にある。
探索順とダンプの判定条件は [補完の仕様](reference/shell.md#completion) で確認できる。

</details>

<a id="zsh"></a>
## zsh の読み込み順を確認する

入口は [~/.zshenv を作る設定](../home/dot_zshenv)。
`ZDOTDIR` を `~/.local/zsh` に変え、以後の設定・履歴・補完キャッシュをそこにまとめる。

```text
すべての起動
  ~/.zshenv → ~/.local/zsh/.zshenv → ローカルの .zshenv
ログイン時
  .zprofile → ~/.local/env.sh → ローカルの .zprofile
対話時
  .zshrc → 補完 → fzf → プロンプト・入力表示
    → 共通エイリアス → ローカルの .zshrc
```

実体は [.zshenv](../home/dot_local/zsh/dot_zshenv)、[.zprofile](../home/dot_local/zsh/dot_zprofile)、[.zshrc](../home/dot_local/zsh/dot_zshrc.tmpl)。
共通環境変数は sh の設定として読み、PATH の重複は zsh の配列側で除く。
ローカルのファイルは存在するときだけ読み込む。
各ファイルの条件と処理順は [zsh 初期化の仕様](reference/shell.md#zsh) にある。

<a id="bash"></a>
## bash の読み込み順を確認する

bash でも [同じ環境変数](../home/dot_local/env.sh) と [エイリアス](../home/dot_local/aliases.sh) を使う。
プロンプトなどの対話設定は bash 用に分けている。

```text
ログイン
  ~/.bash_profile → ~/.profile → ~/.local/bash/.profile
    → ~/.local/env.sh
    → ~/.local/bash_local/.profile（あれば）
    → ~/.local/bash/.bashrc
非ログインの対話起動
  ~/.bashrc → ~/.local/bash/.bashrc
```

入口は [.bash_profile](../home/dot_bash_profile)、[.profile](../home/dot_profile)、[.bashrc](../home/dot_bashrc)。
入口で設定する `BDOTDIR` を使い、[ログイン用](../home/dot_local/bash/dot_profile) と [対話用](../home/dot_local/bash/dot_bashrc) の実体へ進む。
対話用の実体は非対話なら終了し、対話時だけ履歴・端末・補完・プロンプト・fzf・エイリアスを設定する。
個別の処理と条件は [bash 初期化の仕様](reference/shell.md#bash) にある。

<a id="powershell"></a>
## PowerShell の操作とプロファイル

PowerShell のプロファイルで、一覧表示、リポジトリ選択、入力キー、fzf、chezmoi の補完、プロンプトを用意する。
変更先は共通の [profile.ps1](../home/.chezmoitemplates/pwsh/profile.ps1)。
pure-pwsh は導入済みなら読み込むだけで、自動インストールはしない。
[初回導入](../SETUP.md#windows) は別途行う。

プロファイルの配置先は `$PROFILE` に対応する Documents 配下。
OneDrive 管理ならそちらを使うため、配置されない場合は [Documents の検出](environment.md#platforms) を確認する。
通常と OneDrive の両方のテンプレートを別々に編集する必要はない。

<details>
<summary>配置ファイルと実行ポリシーの設定先</summary>

[Documents](../home/Documents/PowerShell/) と [OneDrive](../home/OneDrive/Documents/PowerShell/) のテンプレートが同じ共通内容を参照する。
chezmoi 初期化時の検出結果を使い、一方だけを配置する。
実行ポリシーは共通の [powershell.config.json](../home/.chezmoitemplates/pwsh/powershell.config.json) で指定する。
Unix の pwsh はこのプロファイル配置の対象外。
入力キーや各設定値は [PowerShell の仕様](reference/shell.md#powershell)、検出条件は [Documents 判定の仕様](reference/placement.md#windows) にある。

</details>

<a id="appearance"></a>
## フォント・色・一覧表示

端末の色、フォント名、文字サイズ、ウィンドウ表示は [Alacritty の設定](../home/dot_config/alacritty/alacritty.toml.tmpl) で変える。
テーマの実体は [Nix が提供する資源](environment.md#packages) から読み込む。
macOS のウィンドウ装飾だけはテンプレートで分岐する。

フォントを替えるなら、[導入するフォント](../packages/fonts.nix) と、端末が指定するフォント名を揃える。
macOS では導入後の [フォントのコピー](../SETUP.md#macos-fonts) も必要。
その他の Linux は [fontconfig](../home/dot_config/fontconfig/conf.d/10-nix-fonts.conf)、NixOS は OS 側から公開する。

`ll`・`lt` の見え方は [lsd の設定](../home/dot_config/lsd/config.yaml) と [配色](../home/dot_config/lsd/colors.yaml)。
エイリアスの引数を増やす代わりに、表示する列や並び順をここで変える。
設定の変更は [chezmoi で適用](../SETUP.md#edit-config) する。
設定項目の一覧は [端末の仕様](reference/host.md#terminal) と [一覧表示の仕様](reference/host.md#display) にある。

<details>
<summary>端末を開くシェルやアプリアイコンも変えられる？</summary>

Alacritty は `/usr/bin/env` を通して PATH から zsh を探し、ログインシェルとして開く。
起動するシェルを替えたら、[そのシェルの読み込み経路](#shell) も確認する。
[Alacritty.svg](../home/dot_icons/Alacritty.svg) は Linux へ配置するアイコン資源で、アプリ本体の導入ではない。

</details>

<a id="repositories"></a>
## リポジトリごとの作業へ戻る

`tm` を使う。ghq にあるリポジトリを fzf で選ぶと、Unix では対応する tmux セッションへ移る。
セッションがなければ作るため、プロジェクトごとの端末作業を残して切り替えられる。
Windows では、選んだディレクトリへ移動する。

リポジトリの置き場所を変えたい場合は [Git・ghq の設定](#git) へ。
選択後の処理を変えたい場合は、Unix の [tm.sh](../packages/tm/tm.sh)、Windows の [PowerShell 関数](../home/.chezmoitemplates/pwsh/profile.ps1) を編集する。
Unix のコマンド本体は Nix パッケージなので、[再ビルド・適用](../SETUP.md#edit-tools) も必要。

<details>
<summary>セッションの再利用と tmux 設定</summary>

`tm` は選んだパスを作業場所に持つセッションを探して再利用する。
なければリポジトリ名を元に作り、名前の衝突時は親ディレクトリ名を加える。
tmux 内からはクライアントを切り替え、外からは接続する。選択を取り消すと終了する。
[パッケージ定義](../packages/tm/default.nix) は必要なコマンドを与え、ビルド時に shellcheck を行う。

[tmux の設定](../home/dot_tmux.conf.tmpl) は、同じ `tm` を呼ぶポップアップ、ペイン操作、マウス、作業ディレクトリ、色、ステータスを設定する。
ペインのシェルは親の環境を引き継ぎ、非ログインで起動する。
プラグインは Nix の資源から読み、tmux 側で独自に取得・更新しない。
稼働中のセッションには状態があるため、変更時に作業を消して適用しない。
セッション名の変換・再利用条件、tmux の操作設定は [セッションの仕様](reference/host.md#sessions) にある。

</details>

<a id="git"></a>
## Git の名前・表示・認証

[Git のテンプレート](../home/dot_gitconfig.tmpl) に、ユーザー情報、編集・差分ツール、ページャ、pull、ghq のルートと省略時のユーザーがある。
通常の差分表示は delta、編集と差分ツールは Neovim。
ghq の置き場所を Git 設定に書くことで、シェル以外からも同じ値を使える。

テンプレートを編集し [差分を確認して適用](../SETUP.md#edit-config) する。
Unix の GitHub 認証は gh の credential helper に渡すので、認証だけをやり直すなら [GitHub へのログイン](../SETUP.md#authentication) へ。
Windows には同じ helper を設定しない。鍵やトークンはテンプレートへ書き込まない。
設定する項目と OS 別の動作は [Git の仕様](reference/host.md#git) にある。

<a id="input"></a>
## Mozc の起動時の入力モード

Linux の [ibus_config.textproto](../home/dot_config/mozc/ibus_config.textproto) で
`active_on_launch: true` を指定し、Mozc をひらがな入力で起動する。
配列は `layout: "default"` で OS の設定を引き継ぐ。
GNOME の入力ソースの選択と、選択された Mozc の英数・ひらがなモードは別の状態。
この設定は GNOME で最後に選んだ入力ソースを強制的に変更するものではない。

設定を適用後、ログアウト・ログインして確認する。
Mozc の設定 GUI が管理する `config1.db` やユーザー辞書は管理・上書きしない。
古い `~/.mozc/` が存在する環境では Mozc がそちらを優先するため、実際の設定先を確認する。
Windows と macOS には、この IBus 用設定を配置しない。

<a id="login"></a>
## NixOS のログイン画面

[desktop.nix](../nixos/modules/desktop.nix) で GNOME の GDM を有効にしている。
ログイン画面と、ログイン後のロック画面・デスクトップの設定は別。

| 調整できるもの | 主な設定先 |
|---|---|
| 案内・警告メッセージ | `services.displayManager.gdm.banner` |
| ユーザー一覧の非表示 | `programs.dconf.profiles.gdm` の login-screen 設定 |
| ログイン待機中の自動スリープ | `services.displayManager.gdm.autoSuspend` |
| 自動ログイン | `services.displayManager.autoLogin`。認証を省くので通常は無効のまま使う |
| 入力ソース・アクセシビリティ | GDM 専用の dconf プロファイル |

ユーザー用の dconf 設定を変えても、GDM の設定を変更したことにはならない。
背景画像などの外観変更は GNOME の版に依存し、デスクトップと同じ方法では設定できない項目がある。
現在は GDM の有効化以外を明示的にはカスタマイズしていない。

<a id="clipboard"></a>
## コピーがうまくいかないときは？

tmux 内のバッファと、OS のクリップボード・選択領域は別。
[tmux の設定](../home/dot_tmux.conf.tmpl) は macOS で pbcopy、Linux で Wayland / X11 に応じたコマンドを選ぶ。
Linux のコピー先は PRIMARY を指定しているので、通常のクリップボードと区別する。

まず tmux 外で OS のコピーが動くか、次に tmux が選んだコマンドを利用できるか確認する。
コンテナ内だけで起きるなら、[ホストとの接続範囲](project.md#state) も確認する。
条件ごとのコマンドとプラグインの関係は [コピー処理の仕様](reference/host.md#clipboard) を参照。
