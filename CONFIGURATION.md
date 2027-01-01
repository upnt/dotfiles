# 構成

[Dotfiles](README.md)

このリポジトリには、道具の選択、ホームへ配置する設定、OS の設定があります。
パッケージ管理が道具を導入し、chezmoi が個人設定を届け、各ツールが起動時にそれを読み込みます。

```text
packages/ ── パッケージ管理 ──→ 利用する道具
home/     ── chezmoi        ──→ ホームに配置する個人設定
nixos/    ── NixOS          ──→ マシンのシステム設定
nvim/     ── 設定へのリンク ──→ 個人の編集設定
```

<a id="packages"></a>
## パッケージと設定の管理

Unix の道具を Nix、Windows の道具を winget で選び、個人設定は OS に応じて配置します。
NixOS では、共通の道具にホスト固有の起動・ハードウェア設定を加えてシステムを構築します。

[パッケージの導入先](docs/environment.md#packages) · [設定の配置](docs/environment.md#placement) · [NixOS の組み立て](docs/environment.md#nixos)

現在のパッケージ選択や出力名まで確認する場合は、[パッケージ仕様](docs/reference/packages.md#outputs) へ。
設定ファイル名の変換や OS 別条件は [配置仕様](docs/reference/placement.md#paths) にあります。

<a id="host"></a>
## ホストの操作環境

端末からシェルを開き、補完やプロンプトを使い、リポジトリを選んで作業します。
Unix は zsh / bash と tmux、Windows は PowerShell を使います。
Git の表示・認証、フォント、一覧表示もここで設定します。

[シェルの起動](docs/host.md#shell) · [表示](docs/host.md#appearance) · [リポジトリ選択](docs/host.md#repositories) · [Git](docs/host.md#git)

読み込むファイルと条件を追う場合は [シェル仕様](docs/reference/shell.md)、個々の操作・設定項目は [表示・セッション・Git の仕様](docs/reference/host.md) へ。

<a id="editor"></a>
## 個人の編集環境

Neovim に個人の表示・キー・検索を設定します。
構文解析は tree-sitter、診断や定義移動などは言語サーバーを使います。
サーバー本体は必要な開発環境へ追加し、ホストの基本編集とは分けます。

[設定の読み込み](docs/editor.md#config) · [表示・検索](docs/editor.md#appearance) · [構文解析](docs/editor.md#syntax) · [言語支援](docs/editor.md#lsp)

起動処理、キー、言語別のコマンドと接続条件は [エディタ仕様](docs/reference/editor.md) にあります。

<a id="project"></a>
## プロジェクトの開発環境

プロジェクトが宣言した言語・依存・ビルド条件を使い、そこへ個人の編集環境を接続します。
開発環境への接続機能は現在開発中です。Docker と Nix を使う構成を検討しています。

[接続の流れ](docs/project.md#connection) · [ツールの分担](docs/project.md#tools) · [設定する場所](docs/project.md#settings)

渡すパラメータ、構築対象、共有状態と検証範囲は [接続仕様](docs/reference/project.md) へ。

<a id="updates"></a>
## 版の更新と検査

外部の版はロックファイルへ記録し、ワークフローで更新 PR を作ります。
CI はパッケージのビルドや設定の導入・基本起動を確認します。

[版の管理](docs/environment.md#versions) · [検査する範囲](docs/environment.md#checks) · [実際の更新手順](SETUP.md#update)

ワークフローの処理順、権限、検査対象は [自動処理の仕様](docs/reference/automation.md) にあります。

<a id="status"></a>
## 対応状況

| 対象 | 現在の範囲 |
|---|---|
| Unix のホスト | Nix と chezmoi の定義あり。CI は複数 Linux / macOS で導入と基本起動を確認する構成 |
| NixOS | ホスト別のシステム定義と、CI のビルド確認あり |
| Windows のホスト | winget と Git・PowerShell 設定あり。Unix 用設定は配置しない |
| Windows の Neovim | パッケージは導入対象だが、この dotfiles の設定は配置しない |
| 開発環境への接続 | 編集層・言語支援の出力と接続設定を準備中。CI は実接続まで確認しない |
| macOS のシステム・GUI | OS 側で管理。nix-darwin は未構成 |
| Intel Mac | x86_64-darwin の出力宣言は残っているが、nixpkgs 26.11 が非対応のため評価不可 |

CI の確認処理があることと、実機の日常操作がすべて確認済みであることは異なります。
GUI、認証、クリップボード、開発コンテナの実操作は別途確認が必要です。

---

[設定を変更する](SETUP.md#edit-config) · [文書を更新する](docs/maintenance.md)
