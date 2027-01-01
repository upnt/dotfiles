# 開発環境との接続仕様

[プロジェクトでの編集へ戻る](../project.md#connection)

ここでは dotfiles が何を渡すかと、利用時に確認すべき境界を扱う。
接続ツール自体のプロジェクト検出・起動手順の詳細は [外部仕様](https://github.com/upnt/rulebook) に委ねる。

<a id="interface"></a>
## どちらが何を用意する？

| 担当 | 入力・責任 | 相手へ渡すもの |
|---|---|---|
| プロジェクト | ランタイムの定義、道具と版、ビルド・テスト・解析条件 | プロジェクトの環境宣言 |
| dotfiles | 個人の編集用パッケージ、設定、言語支援の選択 | flake の場所と出力名、Neovim 設定 |
| 接続手段 | 両方の宣言を利用して環境を準備・接続 | 利用可能な開発・編集環境と UI 接続 |
| ホストの基盤 | Docker を実行できること、入力・表示 | 接続に必要な実行基盤 |

現在の手段は Docker、Nix、rulebook.nvim / CLI、Neovim。
役割の分担自体は [設計方針](../../DESIGN.md#separation) による。
プロジェクトのビルドは個人の dotfiles がなくても成立することを目指す。

<a id="settings"></a>
## dotfiles が渡す設定

実装：[nvim/init.lua](../../nvim/init.lua)。

| 設定箇所 | 値の作り方・作用 |
|---|---|
| プラグイン宣言 | 接続用のリポジトリを vim.pack に追加 |
| `vim.g.rulebook.flake` | stdpath(config) の実パスを求め、その親をリポジトリのルートとして渡す。実パスを得られなければ元の設定パスを使う |
| `vim.g.rulebook.packages` | `rulebook` 出力を追加対象として渡す |
| `vim.g.rulebook.languages` | filetype ごとの出力名を 1 要素のリストへ変換して渡す |

この実パスの計算は、Unix の nvim 設定がクローンへのリンクである配置を前提とする。
Windows の未配置状態まで同じ前提で動作する保証はない。

| filetype のグループ | 指定する出力 |
|---|---|
| python | lsp-python |
| lua | lsp-lua |
| nix | lsp-nix |
| JavaScript / TypeScript と React 用の各 filetype | lsp-typescript |
| go、gomod | lsp-go |
| c、cpp、objc、objcpp、cuda | lsp-c |
| sh、bash | lsp-bash |
| html、css、scss、less、json、jsonc | lsp-web |
| yaml / toml / markdown / dockerfile | 対応する lsp-yaml / lsp-toml / lsp-markdown / lsp-docker |

Rust は出力の選択表に入れず、プロジェクト側のサーバーを利用する。
サーバーの有効化とバッファ接続は [エディタ仕様](editor.md#lsp) の別段階。

<a id="versions"></a>
## CLI とプラグインの取得経路

| 対象 | 宣言・構築 | 版の決定元 |
|---|---|---|
| CLI | flake 入力のソースを [rulebook.nix](../../packages/rulebook.nix) で Go パッケージにする定義 | flake.lock と Go 依存の vendorHash |
| Neovim プラグイン | init の vim.pack 宣言 | nvim-pack-lock.json |

CLI の定義は `cmd/rulebook` を対象とし、CGO を無効化する。
パッケージのテストは無効で、外部側の CI へ委ねる宣言。
定義があることは、この準備中のパッケージが現在ビルド成功していることを意味しない。
両取得経路の整合を確認し、一方の導入だけで他方も揃うとは考えない。

<a id="build"></a>
## 構築・共有する対象

| 対象 | 構成 |
|---|---|
| コンテナ用成果物 | Linux 向け。ホストの Darwin / Windows 用成果物とは分ける |
| 構築経路 | 各 OS とも Nix のコンテナ内で構築・取得する構成 |
| ストア | 共有 Docker ボリューム上の Nix ストア |
| プロジェクトへの提供 | ストアを読み取り専用で提供する構成 |
| 選択 | 編集層と必要な言語支援をプロジェクトごとに選ぶ |
| CI 成果物 | 配布を必須の前提にしない |
| コスト | Linux ホスト自身のストアとコンテナ用ストアの重複がある |

接続側の実際のボリューム名・マウント・起動の仕様は外部側で確認する。
dotfiles の flake 出力だけで、それらの実行状態は定義されない。

<a id="limits"></a>
## 保証しないことと検証の境界

- 同じイメージによる実行結果の完全一致。CPU、環境変数、ユーザー、マウントは変わりうる。
- 編集用補助ツールの完全隔離。Neovim の子プロセスには追加後の PATH が見える。
- 設定変更による稼働中の環境の自動更新。
- 現在の CI による実マウント・UI 接続・各言語操作の確認。
- 一つの lock によるプロジェクトの全依存とホスト・編集環境の一括固定。

ビルド・テストはプロジェクト所定のコマンドと CI で確認する。
適用・再構築・再起動は接続側の仕様に従う。

<a id="state"></a>
## 接続時に確認する状態

| 対象 | 確認すること |
|---|---|
| Git・SSH・トークン | 何をどの経路で利用できるか。秘密情報を宣言へ埋め込まない |
| ソケット・ポート | 接続先に公開するサービスと権限の範囲 |
| ファイル | マウント場所、ユーザー・所有者・書き込み権限 |
| クリップボード | ホスト・UI・コンテナ間の経路。ホストの copy-command だけでは説明できない |
| プラグイン実体・キャッシュ | 保存先と共有範囲。ストアと同じ不変物として扱わない |
| DB・ボリューム・作業データ | 永続化対象、バックアップ、再構築・復旧の影響 |

ストア共有の仕様から、これらの共有・保存方法を推測しない。
開発環境の分離は、無条件のセキュリティ隔離の保証ではない。
