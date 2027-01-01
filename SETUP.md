# セットアップと運用

自分の OS の手順で道具と設定を導入し、必要な認証を行う。
設定の理由や動作を調べたいときは、各手順の関連リンクから説明へ進める。

<a id="tasks"></a>
初回導入：[NixOS](#nixos) · [Linux](#linux) · [macOS](#macos) · [Windows](#windows)

導入後：[設定を編集](#edit-config) · [道具を変更](#edit-tools) · [更新](#update) · [復旧](#recovery)

<details>
<summary>導入するものと、それぞれの管理方法</summary>

| 層 | 内容 | 適用する手段 |
|---|---|---|
| マシン / OS | OS 設定、ドライバ、ログインシェル、Docker 等 | NixOS または OS の管理手段 |
| ホストの道具 | 日常の CLI、基本編集 | NixOS の systemPackages / `nix profile` / winget |
| 個人設定 | シェル、端末、Git、Neovim 等の設定 | chezmoi |
| プロジェクト | ランタイム、ビルド、テスト、依存 | 各プロジェクトの環境定義 |

chezmoi は設定を配置するだけで、パッケージを導入しない。
認証、Docker が動くこと、OS 固有の GUI 設定は別途確認する。

本体と設定を分ける仕組みは [パッケージと設定の管理](docs/environment.md#overview) を参照。

</details>

<a id="install"></a>
## 新しいマシン

<a id="nixos"></a>
### NixOS

インストーラでユーザーを作成する。名前はマシンごとに異なってよい。
Git がない場合も、一時シェルからクローンできる。

```bash
nix-shell -p git --run "git clone https://github.com/upnt/dotfiles ~/.local/share/chezmoi"
cd ~/.local/share/chezmoi
```

新しいホストは、生成済みのハードウェア設定とホスト設定を追加する。
以下の `<hostname>` は実際のホスト名に置き換える。

```bash
mkdir nixos/hosts/<hostname>
cp /etc/nixos/hardware-configuration.nix nixos/hosts/<hostname>/
cp nixos/hosts/workstation/default.nix nixos/hosts/<hostname>/
```

- キーボード配列と `stateVersion` を、そのマシンの `/etc/nixos/configuration.nix` に合わせる。
- `flake.nix` の `hosts` へ `<hostname>.user = { name = "<user>"; fullName = "..."; };` を追加する。
- 新しいファイルを Git の追跡対象にする。Git リポジトリ内の flake から未追跡ファイルは参照できない。

```bash
git add nixos/hosts/<hostname>
nixos-rebuild switch --sudo --flake .#<hostname> --option experimental-features "nix-command flakes"
chezmoi init --apply
gh auth login
```

ホスト設定をコミット・push する。既存ホストでは新しいホストの追加を省略する。
Docker は NixOS 設定の rootless 構成を使う。

<a id="linux"></a>
### その他の Linux

OS の土台を用意する。以下は Debian 系の例。
他のディストリビューションでは同等のパッケージを OS の管理手段で導入する。

```bash
sudo apt-get install -y curl git xz-utils zsh
sudo chsh -s /usr/bin/zsh "$USER"
sh <(curl -fsSL https://nixos.org/nix/install) --daemon
```

systemd を使わない場合は Nix インストーラの `--no-daemon` 構成を使う。
新しいシェルで `nix` が使えることを確認し、ホストの道具、設定の順に導入する。

```bash
nix --extra-experimental-features "nix-command flakes" run nixpkgs#chezmoi -- init upnt
nix --extra-experimental-features "nix-command flakes" profile add ~/.local/share/chezmoi
chezmoi apply
gh auth login
```

開発コンテナを使う場合は、Docker を OS 側で導入し、ユーザーから利用できることを確認する。

<a id="linux-gui"></a>
#### Debian 系の GUI

GUI はディストリビューションの GPU ドライバと組み合わせるため apt から導入する。
Alacritty の設定に新しいキーを使うため、対象は Debian 13 / Ubuntu 26.04 以降。
以下の Chrome の手順は amd64 向け。

```bash
sudo apt-get install -y $(grep -vE '^\s*(#|$)' ~/.local/share/chezmoi/packages/debian-gui.txt)
curl -fsSL -o /tmp/chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
sudo apt-get install -y /tmp/chrome.deb
```

Chrome のパッケージは更新用の apt リポジトリも登録する。

<a id="macos"></a>
### macOS

ログインシェルは標準の zsh を使う。

```bash
sh <(curl -fsSL https://nixos.org/nix/install)
```

新しいシェルを開き、ホストの道具と設定を導入する。

```bash
nix --extra-experimental-features "nix-command flakes" run nixpkgs#chezmoi -- init upnt
nix --extra-experimental-features "nix-command flakes" profile add ~/.local/share/chezmoi
chezmoi apply
gh auth login
```

<a id="macos-fonts"></a>
macOS は `~/.nix-profile` のフォントを自動で参照しないため、初回と `packages/fonts.nix` の変更時にコピーする。

```bash
mkdir -p ~/Library/Fonts/nix
find -L ~/.nix-profile/share/fonts -type f \( -name '*.ttf' -o -name '*.otf' \) -exec cp -f {} ~/Library/Fonts/nix/ \;
```

GUI と Docker は OS 側で別途導入する。nix-darwin によるシステム管理は未構成。

<a id="windows"></a>
### Windows

通常の PowerShell から実行する。パッケージごとに必要な権限昇格を winget が要求する。

```powershell
winget install --id Git.Git -s winget
winget install --id twpayne.chezmoi -s winget
chezmoi init --apply upnt
winget configure -f "$HOME\.local\share\chezmoi\packages\windows.winget" --accept-configuration-agreements
```

PowerShell プロファイルは `Documents\PowerShell`、または OneDrive 管理下の `OneDrive\Documents\PowerShell` に配置する。
場所は `chezmoi init` が検出する。後から「ドキュメント」の場所を変更した場合は、再度 `chezmoi init` を行う。

プロンプトの pure-pwsh は winget ではなく PowerShell Gallery から導入する。

```powershell
Install-Module pure-pwsh
```

Docker Desktop の起動と利用可能なバックエンドは別途確認する。
Windows の Neovim 設定配置・開発コンテナ連携は、現在のホスト設定導入と分けて扱う。
Discord、LINE、Slack、Zoom Workplace など、この winget 定義に含まれないアプリも OS 側で管理する。

<a id="edit-config"></a>
## 設定を変更する

### 配置される設定

変更する設定を [シェル・端末・Git](docs/host.md)、[エディタ](docs/editor.md)、[パッケージ・配置](docs/environment.md) から選び、配置元を編集する。
chezmoi から対象のソースを開く場合は、例えば Git 設定に対して次を使う。

```bash
chezmoi edit ~/.gitconfig
chezmoi diff
chezmoi apply
```

テンプレートの結果は OS やローカルデータで変わるので、適用前の差分を確認する。
配置後のファイルを直接変更しただけではリポジトリへ反映されない。
ただし Neovim の設定はソースへのリンクなので、直接編集がリポジトリの変更になる。
コピーとリンクの違いを確認する場合は [配置の仕組み](docs/environment.md#placement) を参照する。

<a id="edit-tools"></a>
### 道具や言語支援

- ホストの道具：対象 OS のパッケージ定義を変更し、下記の更新と同じ経路でビルド・適用する。unfree を追加するときは許可リストも確認する。
- Neovim のプラグイン：宣言とロックを整合させ、基本起動を確認する。
- 言語支援：サーバー設定、起動候補、必要なパッケージ出力と filetype の対応を揃える。対象プロジェクトで接続と操作を確認する。
- プロジェクトのツールチェーン：このリポジトリではなく、そのプロジェクトの宣言を変更する。

新しい Nix ファイルは Git の追跡対象にしてから flake を検証する。
設定・手順・境界のどれが変わったかに応じて、[文書の更新基準](docs/maintenance.md#changes) も確認する。

<a id="authentication"></a>
## GitHub へのログイン

Unix の GitHub 認証には gh を使う。初回導入で済ませていない場合や、認証し直す場合に実行する。

```bash
gh auth login
```

認証後、Git を使うユーザーと同じユーザーで認証できているか確認する。
トークンや鍵を設定テンプレートへ書き込まない。
Git が認証を渡す先の設定は [Git の仕様](docs/reference/host.md#git) にある。

<a id="update"></a>
## 更新

<a id="update-locks"></a>
### 1. 外部の版を取り込む

Actions の [Update lock files](.github/workflows/update-locks.yml) を手動実行する。
`flake.lock` と `nvim/nvim-pack-lock.json` を更新する PR を作り、そのコミットに対して CI を実行する。

版の更新と、道具の採用・操作方針の変更を区別して確認する。
CI に加え、重要なキー操作、診断・補完・整形、クリップボードなど必要な操作を確認してからマージする。

手元で更新する場合は `nix flake update` と、Neovim の `:lua vim.pack.update()` を使い、両ロックの差分を確認する。
OS 管理のアプリや PowerShell Gallery のモジュールは、このロック更新に含まれない。

<a id="apply"></a>
### 2. マシンへ適用する

手元の変更を先に確認し、編集中の作業を保存する。
`chezmoi update` は取得だけでなく設定適用も行う。Neovim はソースへのリンクなので、新しい設定と古い実行ファイルが一時的に組み合わさる可能性がある。
事前に構築結果を確認したい更新は、稼働中のソースと別のチェックアウトで検証する。

| OS | 設定とソース | ホストの実行ファイル |
|---|---|---|
| NixOS | `chezmoi update` | `sudo nixos-rebuild switch --flake ~/.local/share/chezmoi` |
| その他の Linux / macOS | `chezmoi update` | `nix profile upgrade --all` |
| Windows | `chezmoi update` | `winget configure -f ...` / 必要に応じて `winget upgrade --all` |

実行ファイルの更新は、更新後のクローンを参照して行う。
`nix profile upgrade --all` は dotfiles 以外のプロファイル項目も対象になる。
OS 管理のアプリは、その OS の更新経路で別途更新する。

適用後は必要なシェル・Neovim を起動し直す。
稼働中の開発コンテナが自動で新しい編集層へ切り替わるとは考えず、接続側の手順に従って再構築・再起動する。

<a id="recovery"></a>
### 3. 問題があれば層を分けて復旧する

| 対象 | 復旧するもの | 別に扱うもの |
|---|---|---|
| Nix | 旧世代の実行ファイル、または旧宣言からの再構築 | chezmoi の設定、アプリのデータ |
| chezmoi / Neovim 設定 | 旧コミットの内容を確認して再適用 | ローカル編集、削除・移動済み設定の後始末 |
| Neovim の依存 | 旧ロックと整合するプラグイン実体・生成物 | プラグインが変更した可変データ |
| 開発コンテナ | 対応するプロジェクト定義と編集層で起動し直す | DB、ボリューム、作業データ |
| OS 管理のアプリ | OS のパッケージ管理が提供する復旧方法 | 任意の過去版への復帰は保証しない |

最初に壊れた層と変更前のコミット・世代を確認する。
手元の未コミット変更を保護し、宣言を戻すだけで済むのか、再適用や再起動も必要かを判断する。
データの復元は設定のロールバックとは別であり、必要なデータは別途バックアップする。

<a id="workflow-permissions"></a>
### 更新ワークフローの権限

既定の `GITHUB_TOKEN` を使う場合、リポジトリの Settings → Actions → General で
「Allow GitHub Actions to create and approve pull requests」を許可する。
CI 起動の分岐とトークンの扱いは [権限の仕様](docs/reference/automation.md#permissions) を参照する。

代わりに `FLAKE_UPDATE_TOKEN` シークレットを使う場合は、Contents と Pull requests の読み書き権限を持つ fine-grained PAT を設定する。

<a id="checks"></a>
## 確認と検査

- `nix fmt`：Nix ファイルを整形する。
- `nix flake check`：Nix の評価、書式、対象シェル設定の shellcheck、x86_64-linux では NixOS ホストのビルドを確認する。
- [CI](.github/workflows/ci.yml)：Linux 向け共通パッケージのビルド、複数 Linux / macOS の導入と基本起動、Windows の winget 定義と設定配置を確認する。

CI の成功は、GUI・認証・Docker・LSP の日常操作まで確認済みという意味ではない。
実機で使う層について、次の境界を確認する。

- Docker や言語サーバーがなくてもホストで基本編集できる。
- プロジェクトのビルド・テストが、個人の編集環境に依存しない。
- 通常起動が追跡された設定・ロックの不要な変更を生まない。
- 準備済みの環境での再接続と、通信が必要な初回準備を区別できる。

<a id="cleanup"></a>
## ストレージの整理

NixOS は毎週 30 日より古い世代を整理し、ブートメニューは 10 件に制限する。
その他の Nix プロファイルは必要に応じて手動で整理する。

```bash
nix profile wipe-history --older-than 30d
nix store gc
```

履歴やストアを削除すると、旧環境へ即座に戻せる範囲が減る。
ホストの Nix ストアと、開発コンテナ用 Docker ボリュームのストアは別であり、この操作で両方が整理されるわけではない。
Docker ボリュームはキャッシュと保存すべき作業データを区別し、用途を確認して管理する。
