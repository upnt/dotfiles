# パッケージと設定の管理

[ホーム](../README.md) · [構成](../CONFIGURATION.md)

Git を使うには、Git 本体と、自分の名前や表示方法などの設定が必要になる。
この dotfiles では、その二つを別に管理している。
道具を増やすときと、使い方を変えるときで、変更する場所が違う。

<a id="overview"></a>
## 実行ファイルと個人設定を別々に用意する

道具の本体は **Nix または OS のパッケージ管理** で入れる。
個人設定は **chezmoi** がホームディレクトリへ配置する。
たとえば Git を追加するのはパッケージ定義、自分の名前を変えるのは Git の設定。

```text
packages/ の選択 ── パッケージ管理 ──→ 実行できる道具
home/ の設定    ── chezmoi        ──→ 各ツールが読む設定
```

chezmoi の適用だけで Git 本体が入るわけではない。
反対に、パッケージを更新しても個人設定を自動で書き換える構成ではない。

道具を増やしたいなら [導入先](#packages)、設定を変えたいなら [配置の仕組み](#placement) へ。
すぐ作業する場合は [設定の編集手順](../SETUP.md#edit-config) を使う。

<a id="packages"></a>
## OS に応じたパッケージの導入

NixOS ではシステムの一部として、その他の Linux / macOS ではユーザーの Nix プロファイルへ導入する。
Windows は winget、Debian 系の GUI は apt を使う。
GUI を OS 側で管理するのは、その OS のドライバなどと組み合わせるため。

Unix 共通の道具は [common.nix](../packages/common.nix)、フォントは [fonts.nix](../packages/fonts.nix) で選ぶ。
Windows の選択は [windows.winget](../packages/windows.winget)、Debian 系の GUI は [debian-gui.txt](../packages/debian-gui.txt) にある。
Nix の unfree パッケージを追加する場合は [許可リスト](../packages/unfree.nix) も確認する。

編集用の道具と言語サーバーは、[編集環境として別に提供する](editor.md#tools)。
ホストの共通パッケージへ、プロジェクト用のランタイムや言語サーバーをまとめて入れることはしない。

<details>
<summary>Nix、プロファイル、flake は何をする？</summary>

Nix は、パッケージとその依存を組み立て、ストアへ保存する。
プロファイルは、その中からユーザーが利用する道具を選び、コマンドを公開する仕組み。
ストアにあるすべての道具が、自動で使えるようになるわけではない。

[flake.nix](../flake.nix) は、このリポジトリの入力と構築対象をまとめる入口。
Linux と Darwin のパッケージ集合を選び、対象 OS・CPU に合った出力を作る。
NixOS は、パッケージに加え OS の設定も Nix から構築する。
[ホスト別の組み立て](#nixos) はそのための設定。
入力・対象システム・許可条件は [パッケージの入力仕様](reference/packages.md#inputs) にある。

</details>

<details>
<summary>flake の各出力を知りたい</summary>

| 出力 | 内容と使い道 |
|---|---|
| `packages.<system>.default` | 共通 CLI・フォント・シェルプラグイン。NixOS 以外のホストに導入 |
| `packages.<system>.editor` | Neovim と補助ツール。ホストの基本編集と、コンテナ向け編集層 |
| `packages.<system>.lsp-*` | 言語別サーバーと補助ツール。default には含めない |
| `nixosConfigurations.<host>` | ホスト別のシステム設定 |
| `formatter.<system>` / `checks.<system>` | 整形と検査 |

NixOS は default を丸ごと入れる代わりに、同じ構成要素をシステム側で組み合わせる。
各出力の構築元と利用条件は [出力の仕様](reference/packages.md#outputs)、具体的な宣言は [flake.nix](../flake.nix)、正確なリビジョンは [flake.lock](../flake.lock) にある。

</details>

シェルや端末が使うプラグイン・テーマは [shell-plugins.nix](../packages/shell-plugins.nix) が提供する。
利用する設定がその配置場所を参照するため、[本体と設定の両方を更新・適用する](../SETUP.md#apply) 必要がある。

<details>
<summary>プラグインやテーマのパスはどう決まる？</summary>

パッケージは資源を `share/dotfiles/` 以下へ公開する。
NixOS は `/run/current-system/sw/share/dotfiles`、その他は `~/.nix-profile/share/dotfiles` から利用する。
[nix-share テンプレート](../home/.chezmoitemplates/nix-share) が OS に応じてパスを選び、シェル・tmux・端末の設定へ埋め込む。
公開する資源の対応は [パッケージ資源の仕様](reference/packages.md#resources) にある。

</details>

<a id="placement"></a>
## 配置元からホームへの反映

[home/](../home/) の中身が配置元になる。
たとえば `home/dot_gitconfig.tmpl` は、テンプレートを展開して `~/.gitconfig` へ配置する。
Git は配置後のファイルを読み、リポジトリ内のテンプレートを直接は読まない。

名前の `dot_` は配置先の `.`、末尾の `.tmpl` は OS やホームの場所に応じて内容を作る印。
[.chezmoiroot](../.chezmoiroot) が home/ を配置元に選んでいるので、文書やパッケージ定義はホームへコピーされない。

設定を変える場合は、配置元を編集して [差分を確認・適用する](../SETUP.md#edit-config)。
配置済みファイルだけを編集すると、その変更はリポジトリに残らない。

**Neovim だけはコピーではなくリンク**になっている。
Unix の `~/.config/nvim` を編集すると、クローン内の `nvim/` が直接変わる。
[エディタの設定を編集する場合](editor.md#config) と、コピーされる設定の編集はここが異なる。

<details>
<summary>ほかの chezmoi のファイル名はどう読む？</summary>

| 名前 | 処理 |
|---|---|
| `dot_local` など | 配置先は `.local` などになる |
| `*.tmpl` | テンプレートを評価し、この拡張子を除いて配置する |
| `symlink_*` | 内容をリンク先としてシンボリックリンクを作る |
| `.chezmoitemplates/` | 別のテンプレートから使う共通部分 |
| `.chezmoiignore` | 配置しない対象を指定する |

Neovim のリンク先を決める実体は [symlink_nvim.tmpl](../home/dot_config/symlink_nvim.tmpl)。
chezmoi 自身の設定は [初期化テンプレート](../home/.chezmoi.toml.tmpl) から作り、編集・マージに Neovim、差分表示に delta を使う。
各ソースと配置先の対応は [配置パスの仕様](reference/placement.md#paths)、入力データは [テンプレートの仕様](reference/placement.md#templates) にある。

</details>

<a id="platforms"></a>
## OS ごとの配置対象

変わる。[.chezmoiignore](../home/.chezmoiignore) が、Windows へ Unix のシェル・tmux・`.config/` 等を配置しないようにしている。
Unix へ Windows 用 PowerShell プロファイルを配置することもない。
そのため、Windows で Neovim 本体を入れても、この dotfiles のエディタ設定は配置されない。

PowerShell は Documents の実際の場所を調べ、通常の Documents と OneDrive 側の一方へ配置する。
[配置先の検出](host.md#powershell) と [場所を変えたときの手順](../SETUP.md#windows) を参照。

フォントも OS によって公開方法が違い、NixOS と macOS へ Linux 用のユーザー fontconfig を配置しない。
見え方を変える場合は [フォントの設定](host.md#appearance) へ。
除外条件の一覧は [配置条件の仕様](reference/placement.md#filters) にある。

<a id="nixos"></a>
## NixOS のシステム構成

flake の `hosts` がホスト名とユーザー情報を持ち、ホストごとの `default.nix` を読み込む。
そこから、マシン固有のハードウェア設定と、共通のシステム・デスクトップ設定を組み合わせる。

```text
flake.nix の hosts
  → nixos/hosts/<hostname>/default.nix
     ├─ hardware-configuration.nix
     ├─ nixos/modules/base.nix
     └─ nixos/modules/desktop.nix
```

[workstation](../nixos/hosts/workstation/default.nix) は起動方式、キーボード配列、`stateVersion` を持つ。
[ハードウェア設定](../nixos/hosts/workstation/hardware-configuration.nix) はそのマシンのディスク・起動・CPU 情報で、別マシンへ流用しない。
`stateVersion` は状態の互換性に関わる値なので、リリース更新に合わせて機械的に上げない。

[base.nix](../nixos/modules/base.nix) は Nix、GC、ネットワーク、ロケール、ユーザー、シェル、共通パッケージ・フォントを設定する。
Docker は rootless で動かし、ユーザーのソケットを指す環境変数も用意する。
[desktop.nix](../nixos/modules/desktop.nix) は GNOME、日本語入力、入力ソース、印刷、音声、GUI アプリを担当する。

マシン固有の変更は hosts、共通変更は該当モジュールへ。
新しいマシンを追加する手順は [NixOS のセットアップ](../SETUP.md#nixos)、各モジュールの入力と作用は [システム構成の仕様](reference/packages.md#nixos) にある。

<a id="versions"></a>
## ロックファイルによる版の記録

使う道具の選択はパッケージ定義やエディタ設定、正確な取得リビジョンはロックファイルにある。
Nix の入力は `flake.lock`、Neovim プラグインは `nvim-pack-lock.json`。
通常の更新では、両方を一つの PR で確認する。

更新処理は [update-locks.yml](../.github/workflows/update-locks.yml) にある。
マージしただけではマシンへ適用されず、[自分のタイミングで更新する](../SETUP.md#update)。
OS 側のアプリやプロジェクトの依存は、この二つの lock とは別の更新元を持つ。

<details>
<summary>更新 PR はどう作られ、なぜ CI を直接起動する？</summary>

ワークフローは Nix、Neovim の順に lock を更新し、差分があれば更新ブランチへコミット・push して PR を作成または更新する。
一時 XDG ディレクトリと設定へのリンクを使い、実行中に作られる状態をコミット対象から分ける。
更新ジョブには書き込み権限やPATを渡さず、別の公開ジョブへ二つのロックだけを渡す。
公開ジョブは成果物を実行せず、指定したファイルだけをコミットする。

既定の `GITHUB_TOKEN` が作る push / PR では通常の PR ワークフローが起動しないため、CI を `workflow_dispatch` で直接起動する。
`FLAKE_UPDATE_TOKEN` の経路では通常の PR による起動へ任せる。
[必要な権限の設定](../SETUP.md#workflow-permissions) は運用手順にある。

GitHub Actions 自体の版は [Dependabot](../.github/dependabot.yml) が別の PR で更新する。
処理の条件と順序は [lock 更新の仕様](reference/automation.md#updates) にある。
初回 bootstrap の取得先や CI の OS まで、すべてが flake の lock で固定されるわけではない。

</details>

<a id="checks"></a>
## CI が確認する範囲

CI はパッケージのビルド、設定の導入、シェルやエディタの基本起動を確認する。
GUI、認証、クリップボード、実際の開発コンテナの操作まで確認するものではない。
自分が使う操作は [適用後の確認](../SETUP.md#checks) も行う。

<details>
<summary>検査対象とジョブの内訳</summary>

[flake.nix](../flake.nix) に Nix の整形と対象シェル設定の shellcheck がある。
生成されたハードウェア設定は整形対象外。shellcheck は指定したファイルを検査し、実行時の source 先は追わない。
zsh や未展開テンプレートを同じ検査で保証するわけではない。

[ci.yml](../.github/workflows/ci.yml) の分担：

| ジョブ | 確認対象 |
|---|---|
| `nix` | flake check、Linux 向け共通パッケージ、対応システムでの NixOS ホスト構築 |
| `linux` | 複数ディストリビューションでの導入、ログイン環境、補完、Neovim、tmux |
| `macos` | 導入、zsh の補完、Neovim の基本起動 |
| `windows` | winget 定義と Git・PowerShell 設定の配置 |
| `ci` | ジョブ結果を集約する必須チェック用の名前 |

全出力の評価は、全出力のビルドではない。
default のビルドだけで、独立した接続 CLI や言語サーバー出力の全ビルドを確認したことにはならない。
定期実行は、更新される CI 環境への追従確認も兼ねる。
検査コマンドの対象条件は [flake 検査の仕様](reference/automation.md#checks)、起動イベントとジョブは [CI の仕様](reference/automation.md#ci) にある。

</details>

<a id="state"></a>
## 設定と、利用中に生まれる状態

このリポジトリが保存するのは主に環境の宣言と設定。
シェル履歴、エディタのデータ、キャッシュ、鍵やトークン、DB などは、それぞれの利用環境に保存される。

ロックを戻しても、それらのデータは戻らない。
Nix の旧世代やキャッシュも、[ストレージの整理](../SETUP.md#cleanup) で消えることがある。
作業データのバックアップと [環境の復旧](../SETUP.md#recovery) は分けて考える。

<details>
<summary>リポジトリ内の補助ファイル</summary>

[.gitignore](../.gitignore) は Nix のビルド結果へのリンクを追跡しないための設定。
[images/](../images/) は外観の参考、[LICENSE](../LICENSE) はライセンス。
マシン固有のローカル設定は、読む入口だけを用意しており、その中身まではこのリポジトリから再現しない。

</details>
