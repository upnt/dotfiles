# 更新・検査・整理の仕様

[更新の説明へ戻る](../environment.md#versions) · [実行する手順](../../SETUP.md#update)

版を選び直す処理、マシンへ適用する処理、古い状態を消す処理は別。
更新処理は [lock の更新](#updates)、検証範囲は [検査](#checks)、削除の影響は [整理](#cleanup) へ。

<a id="updates"></a>
## lock 更新ワークフロー

実装：[update-locks.yml](../../.github/workflows/update-locks.yml)。

| 段階 | 処理・条件 |
|---|---|
| 起動 | workflow_dispatch による手動実行 |
| Nix | `nix flake update` |
| エディタ | リポジトリの nvim/ を一時 config へリンクし、editor 出力を headless 起動 |
| 状態の分離 | config、data、state、cache を RUNNER_TEMP 配下へ分ける |
| プラグイン | `vim.pack.update(nil, { force = true })` |
| 差分なし | PR 処理を終了 |
| 差分あり | 更新ブランチへコミット・force push |
| PR | 開いているものがなければ作成。あればブランチを更新 |
| CI | トークンの条件によって直接 dispatch または通常 PR による起動 |

通常のブランチ名はワークフローの `BRANCH` で指定する。
同じブランチを再利用するため、検証中のコミットが後の実行で置き換わりうる。
マシンへパッケージを自動適用する処理ではない。

<a id="permissions"></a>
## トークンと権限

| 条件 | 動作 |
|---|---|
| FLAKE_UPDATE_TOKEN なし | github.token を checkout・push・PR へ利用。CI を更新ブランチに workflow_dispatch |
| FLAKE_UPDATE_TOKEN あり | PAT を利用。通常の PR イベントによる CI に任せる |
| ワークフロー権限 | contents、pull-requests、actions の write |
| リポジトリ設定 | Actions による PR 作成を許可 |

運用上の設定は [権限の手順](../../SETUP.md#workflow-permissions)。
Actions 自体の参照コミットは [dependabot.yml](../../.github/dependabot.yml) が月次の PR で更新する。

<a id="checks"></a>
## flake の検査

実装：[flake.nix](../../flake.nix)。

| 検査 | 対象・条件 |
|---|---|
| format | `.nix` 全体。ただし hardware-configuration.nix を除外 |
| shellcheck | home/ の profile、bashrc、bash_profile、共通 env・aliases、bash の実体 |
| source の扱い | 実行時パスを追わないため SC1091 を除外 |
| ホスト構築 | x86_64-linux の checks に全 nixosConfigurations の toplevel を追加 |
| formatter | nixfmt-tree。生成されたハードウェア設定を除外 |

テンプレートの展開結果や zsh の動作は、この shellcheck 一つでは検査しない。

<a id="ci"></a>
## CI の実行条件と対象

実装：[ci.yml](../../.github/workflows/ci.yml)。

起動は main への push、main 向け PR、定期実行、手動実行。
通常の権限は contents の read。

| ジョブ | 対象・処理 |
|---|---|
| nix | Linux の x86_64 / aarch64 ランナー。flake check と default のビルド |
| linux | Debian、Ubuntu、Fedora、Arch のコンテナ。OS の依存・一般ユーザーを用意し、単一ユーザー Nix と設定を導入 |
| Linux の基本確認 | コマンド・環境変数、fzf、補完、プロンプト、Neovim の headless 起動、tmux の起動とステータス |
| Linux の文書確認 | ローカルリンク・アンカー・フェンス・details、LSP の静的設定と追加検索キーの仕様表 |
| macos | Nix・設定を導入し、zsh の補完と Neovim を基本確認 |
| windows | winget 定義の validate、chezmoi の導入、Git と PowerShell 設定ファイルの存在 |
| ci | 全ジョブの成功を集約。失敗・キャンセル・スキップなら失敗 |

実際の対象イメージ・ランナーの文字列はワークフローで選ぶ。
定義されたパッケージ出力すべてのビルド、GUI の操作、認証、開発コンテナへの実接続は対象外。

<a id="cleanup"></a>
## 世代とストレージの整理

| 対象 | 現在の方針 |
|---|---|
| NixOS の GC | 毎週、30 日より古い世代を削除 |
| ストア最適化 | 自動 |
| workstation のブートメニュー | 10 世代に制限 |
| その他の Nix プロファイル | 手動で履歴整理・GC |
| Docker のストア・ボリューム | ホストの Nix GC とは別 |
| 作業データ | 環境のキャッシュと分け、必要なものは別途保存 |

実装は [base.nix](../../nixos/modules/base.nix)、[ホスト設定](../../nixos/hosts/workstation/default.nix)。
削除すると旧環境へ即座に戻せる範囲が減る。
[整理手順](../../SETUP.md#cleanup) では削除対象の用途を確認してから実行する。
