# Dotfiles

[![CI](https://github.com/upnt/dotfiles/actions/workflows/ci.yml/badge.svg)](https://github.com/upnt/dotfiles/actions/workflows/ci.yml)

Dotfiles は、シェルやエディタなど、普段使う道具の設定ファイルです。
このリポジトリでは、その設定と必要なパッケージを管理し、**使い慣れた操作環境と、プロジェクトごとの開発環境を分けて用意します。**

## Usage

自分の OS の手順に沿って、必要な道具を導入し、設定を配置します。

[NixOS](SETUP.md#nixos) · [Linux](SETUP.md#linux) · [macOS](SETUP.md#macos) · [Windows](SETUP.md#windows)

導入後は通常どおり端末やエディタを使えます。
リポジトリを選んで作業するには `tm`、設定を自分好みに変えるには [設定の編集手順](SETUP.md#edit-config) を使います。
新しい版を取り込むときは [更新手順](SETUP.md#update) を参照してください。

## 特徴

### プロジェクトを切り替えても、操作はいつものまま

言語やビルド道具はプロジェクトの環境に置き、キー操作や見た目は個人の編集設定として共通に使います。
プロジェクトごとにホストの言語を入れ替えたり、個人のエディタのためにチームの開発イメージを変えたりせずに済む構成を目指しています。

[環境を分ける理由](DESIGN.md#separation) · [開発環境へ編集環境を接続する仕組み](docs/project.md#connection)

開発環境の接続は準備中です。現在の [対応状況](CONFIGURATION.md#status) を確認してください。

### 道具と設定を、同じ宣言から用意できる

Unix のパッケージは Nix、Windows は winget で選び、chezmoi で個人設定を配置します。
何を導入し、どこへ設定するかがリポジトリに残るので、別のマシンを準備するときも、手作業で設定を集め直す必要が減ります。
OS 固有の GUI・ドライバ・認証などは別に管理します。

[パッケージの導入](docs/environment.md#packages) · [設定ファイルの配置](docs/environment.md#placement)

### 更新する内容と、適用するタイミングを選べる

Nix と Neovim プラグインの版はロックファイルに記録し、更新 PR でまとめて確認します。
マージしただけではマシンを更新せず、各マシンで適用するタイミングを決められます。
ただし、設定・実行ファイル・作業データが一括で切り替わるわけではありません。

[版を記録・更新する仕組み](docs/environment.md#versions) · [更新と復旧](SETUP.md#update)

## 構成

普段の操作はホストに、コードを実行する条件はプロジェクトに置きます。
個人の編集設定を両方で使うことで、開発環境が違っても操作の習慣を保ちます。

| 環境 | 主に設定するもの |
|---|---|
| [ホストの操作環境](docs/host.md) | シェル、端末、フォント、Git、リポジトリ選択 |
| [個人の編集環境](docs/editor.md) | エディタの見た目・キー、検索、構文解析、言語支援 |
| [プロジェクトの開発環境](docs/project.md) | 実行環境と編集環境の接続。言語・依存・ビルド条件は各プロジェクトで宣言 |

これらの [パッケージ・配置・更新を管理する構成](CONFIGURATION.md) も用意しています。
各ページから、動作の説明、設定の編集先、詳細仕様へ進めます。

<details>
<summary>外観</summary>

### Linux

![Linux の操作環境](images/linux_ui.png)

### Windows

![Windows の操作環境](images/windows_ui.png)

画像は外観の参考です。

</details>
