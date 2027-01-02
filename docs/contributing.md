# 開発・保守

設定の変更方法は [カスタマイズ](configuration.md)、依存の更新方法は [更新と復旧](updating.md) を参照してください。

## ディレクトリ構成

```text
home/           chezmoi で配置する設定と共通テンプレート
nvim/           Neovim の設定とプラグインのロック
packages/       パッケージの選択と自作コマンドの Nix 定義
nixos/          共通モジュールとマシン別のシステム設定
scripts/        明示的に実行する導入・検査スクリプト
docs/           利用ガイドと設計方針
docs/reference/ 設定・起動条件の詳細
.github/        CI、依存更新、Dependabot
```

## 変更を確認する

リポジトリのルートで実行します。

```sh
nix fmt
nix flake check
nvim --clean -l scripts/check-docs.lua
git diff --check
```

新しいファイルは `git add` してから Nix の検査を行ってください。
Git 管理された flake は未追跡のファイルを含みません。
`nix flake check` は x86_64-linux では NixOS ホスト全体もビルドするため、時間と空き容量が必要です。
検査内容と CI の対象は [自動処理のリファレンス](reference/automation.md#checks) にまとめています。

導入スクリプトのテストだけを行う場合は、次を実行します。
ダウンロードと sudo はモックに置き換わり、実際のインストールは行いません。

```sh
sh scripts/test-installers.sh
```

## 文書を更新する

利用者向けの説明は、README と `docs/` 直下にあります。
起動順、コマンド、パッケージ出力などの詳細は `docs/reference/` に置きます。

- 手順は、そのページだけで実行できるように書きます。前提条件と確認方法も添えてください。
- 説明を複数のページへコピーせず、必要な箇所からリンクします。
- 見出しは「設定を編集する」「フォント」のように、操作や対象をそのまま書きます。
- ファイル名を変えた場合は、文書内のリンクとソースのコメントも確認してください。
- 開発中の機能は、利用できる機能と分けて説明します。
- ロックのリビジョンだけが変わった場合、文書へ版を転記する必要はありません。

文書検査はローカルリンク、アンカー、コードブロック、`details` の対応を確認します。
[エディタのリファレンス](reference/editor.md) にある LSP の起動設定と検索キーもソースと照合します。
外部リンクの可用性や説明の正しさは自動では検証しないため、変更した手順は文章としても確認してください。

今回の文書構成では、以下を参考にしています。本文はこのリポジトリの設定に合わせて記述しています。

- [chezmoi: Daily operations](https://www.chezmoi.io/user-guide/daily-operations/) — 日常の操作とコマンドの説明
- [mise: Getting started](https://mise.jdx.dev/getting-started.html) — 導入から確認までの手順
- [Starship: Guide](https://starship.rs/guide/) — 概要、インストール、設定の分離
