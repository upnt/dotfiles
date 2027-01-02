# 更新と復旧

[README](../README.md) / 更新と復旧

依存の版を更新する作業と、それを各マシンへ適用する作業は別です。
PR をマージしただけではマシンの設定やパッケージは変わりません。

<a id="locks"></a>
## 依存の版を更新する

GitHub Actions の [Update lock files](../.github/workflows/update-locks.yml) を、
既定ブランチから手動実行します。
`flake.lock` と `nvim/nvim-pack-lock.json` を更新する PR が作成されます。

CI の結果と差分を確認してからマージしてください。
重要なキー操作、言語支援、クリップボードなどは実機でも確認します。
パッケージの採用や操作方法の変更は、依存の版だけの更新とは分けて扱います。

手元で更新する場合は、リポジトリで次を実行します。

```sh
nix flake update
```

Neovim のプラグインは、通常の設定を読み込んだ状態で次を実行します。

```vim
:lua vim.pack.update()
```

Unix の Neovim 設定はクローンへのリンクなので、ロックの変更もリポジトリに記録されます。
両ロックの差分を確認してコミットしてください。
apt・winget のアプリ、PowerShell Gallery のモジュールは、この更新には含まれません。

<a id="apply"></a>
## マシンへ適用する

まず手元の変更を確認し、編集中の作業を保存してください。
`chezmoi update` は Git からの取得に加え、設定の適用も行います。
特に Neovim はソースへのリンクなので、パッケージの更新前に新しい設定が見える場合があります。
大きな変更を試すときは、稼働中のソースとは別のチェックアウトで検証してください。

### NixOS

```sh
chezmoi update
sudo nixos-rebuild switch --flake ~/.local/share/chezmoi
```

ホスト名に対応する設定が `flake.nix` にあることが前提です。

### その他の Linux / macOS

```sh
chezmoi update
nix profile upgrade --all
```

`--all` は dotfiles 以外のプロファイル項目も更新します。
個別に管理しているものがある場合は、更新対象を確認してください。
macOS でフォントが変わった場合は、[コピー手順](install.md#macos-fonts)も実行します。

### Windows

```powershell
chezmoi update
winget configure -f "$HOME\.local\share\chezmoi\packages\windows.winget" --accept-configuration-agreements
```

導入済みアプリの版更新は Windows 側の更新経路も使います。
`winget upgrade --all` は、このリポジトリ以外で入れたアプリも対象になるので、実行前に確認してください。

### 適用後の確認

新しいシェルと Neovim を開き、普段使うコマンドとキー操作を確認します。
認証、GUI、クリップボード、各プロジェクトのテストは、CI の基本起動検査だけでは確認できません。
Chrome の更新後は、ブラウザも再起動してください。

<a id="recovery"></a>
## 問題が起きたら

まず、変更前のコミットや Nix の世代を確認します。
未コミットの作業を保存したうえで、どこを戻す必要があるかを切り分けてください。

| 問題のある箇所 | 復旧の考え方 |
|---|---|
| Nix のパッケージ・システム | 旧世代へ戻すか、旧宣言から再構築する。個人設定とアプリのデータは別に戻す |
| chezmoi の設定 | 旧コミットの内容を確認して再適用する。ローカル編集や削除済みファイルの扱いに注意する |
| Neovim の依存 | 旧ロックに加え、導入済みプラグインと生成パーサも整合させる |
| apt・winget のアプリ | OS 側の復旧方法を使う。任意の過去版へ戻せるとは限らない |
| 作業データ・DB・認証情報 | 設定のロールバックとは別に、バックアップから復元する |

NixOS はブートメニューから旧世代を起動する方法もあります。
設定だけを戻しても、プロセス、キャッシュ、プラグインのデータまで元に戻るわけではありません。

<a id="cleanup"></a>
## 古い世代を整理する

NixOS は毎週、30日より古い世代を整理します。workstation のブートメニューは10件までです。
その他の Nix プロファイルでは、必要に応じて手動で整理します。

```sh
nix profile wipe-history --older-than 30d
nix store gc
```

整理すると、旧環境へすぐに戻せる範囲が減ります。
Docker のボリュームは別管理です。キャッシュと保存すべき作業データを区別して扱ってください。

<a id="workflow-permissions"></a>
## 更新ワークフローを設定する

リポジトリの Settings → Actions → General で
「Allow GitHub Actions to create and approve pull requests」を許可します。
通常は既定の `GITHUB_TOKEN` で動きます。

代わりに `FLAKE_UPDATE_TOKEN` を設定する場合は、このリポジトリだけを対象にした fine-grained PAT を使い、
Contents と Pull requests の読み書き権限を付けてください。
トークンは書き込み用のジョブだけに渡します。
ジョブの分離と CI の起動方法は [自動処理のリファレンス](reference/automation.md#permissions) にあります。
