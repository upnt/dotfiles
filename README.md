# Dotfiles

[![CI](https://github.com/upnt/dotfiles/actions/workflows/ci.yml/badge.svg)](https://github.com/upnt/dotfiles/actions/workflows/ci.yml)

シェル、端末、Neovim などの個人設定と、普段使うパッケージを管理しています。
Unix のパッケージは Nix、Windows は winget で導入し、設定ファイルは chezmoi で配置します。

個人用の設定です。そのまま使う場合も、Git の名前・メールアドレス、リポジトリの保存先、
NixOS のホスト設定は自分の環境に合わせて変更してください。

## インストール

[NixOS](docs/install.md#nixos) · [Linux](docs/install.md#linux) · [macOS](docs/install.md#macos) · [Windows](docs/install.md#windows)

| OS | 管理しているもの |
|---|---|
| NixOS | システム、GNOME、共通パッケージ、個人設定 |
| その他の Linux | Nix のパッケージと個人設定。Debian 系の GUI は apt |
| macOS（Apple Silicon） | Nix のパッケージと個人設定。システムと GUI アプリは別途導入 |
| Windows | winget のパッケージと Git・PowerShell の設定。Neovim の設定は未対応 |

Intel Mac は現在の nixpkgs がサポートしていません。
開発コンテナへエディタを接続する機能は開発中です。

## 主な設定

- **シェル**：Unix は zsh と pure、Windows は PowerShell と pure-pwsh。fzf による履歴検索など。
- **リポジトリ操作**：ghq で管理し、`tm` で選択。Unix ではリポジトリごとの tmux セッションを開きます。
- **エディタ**：Neovim、Monokai Pro、tree-sitter、fzf-lua。言語サーバーは実行ファイルがある環境で有効になります。
- **Git**：delta による差分表示、GitHub CLI、lazygit。
- **AI**：OpenCode。
- **デスクトップ**：NixOS の GNOME と Mozc。Alacritty と UDEV Gothic の表示設定。

## ドキュメント

- [使い方](docs/usage.md) — リポジトリ選択、編集、AI、日本語入力
- [カスタマイズ](docs/configuration.md) — 設定の編集・適用、パッケージの追加
- [更新と復旧](docs/updating.md) — ロックの更新、マシンへの適用、ロールバック
- [安全な利用](docs/security.md) — AI の隔離、認証情報、ディスク暗号化
- [設計方針](docs/design.md) — ホストとプロジェクトを分ける理由、開発中の構成
- [開発・保守](docs/contributing.md) — 検査コマンドと文書の更新

## スクリーンショット

画像は外観の参考です。現在の設定と異なる場合があります。

<details>
<summary>Linux / Windows</summary>

![Linux の操作環境](images/linux_ui.png)

![Windows の操作環境](images/windows_ui.png)

</details>
