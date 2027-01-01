# エディタの仕様

[編集の説明へ戻る](../editor.md)

設定が読まれる順序は [起動処理](#startup)、操作を調べるなら [キー](#keys)、言語ごとの設定は [サーバー一覧](#languages) へ。
実装は [init.lua](../../nvim/init.lua)、[lsp/](../../nvim/lsp/)、[編集ラッパー](../../packages/editor/default.nix)。

<a id="startup"></a>
## 起動処理

| 順序 | 処理 | 条件・作用 |
|---|---|---|
| 1 | リーダー・表示 | mapleader、maplocalleader、行番号、相対行番号、signcolumn、折り返しを設定 |
| 2 | `vim.pack.add` | 宣言したプラグインを追加 |
| 3 | 配色 | monokai-pro の設定、colorscheme、lualine のテーマ |
| 4 | パーサ準備 | nvim-treesitter の install に対象一覧を渡す |
| 5 | FileType 登録 | tree-sitter の start が成功したバッファに indentexpr を設定 |
| 6 | 検索 | fzf-lua を初期化しキーを登録 |
| 7 | LSP | 各候補の cmd の先頭が実行可能なら `vim.lsp.enable` |
| 8 | 接続設定 | flake の場所、追加パッケージ、言語対応をグローバル設定へ渡す |

プラグイン追加は起動時にまとめて行う。独自の遅延ロード機構は設けていない。
設定を読んだ後に道具が PATH へ現れても、この有効化ループ自体を自動でやり直す処理はない。

<a id="plugins"></a>
## プラグインの選択と状態

| 役割 | 宣言 |
|---|---|
| 配色 | monokai-pro.nvim |
| アイコン | nvim-web-devicons |
| ステータス | lualine.nvim |
| 構文解析 | nvim-treesitter。追従対象は main |
| 検索 | fzf-lua |
| 開発環境への接続 | rulebook |

宣言は init、取得リビジョンは [nvim-pack-lock.json](../../nvim/nvim-pack-lock.json)。
宣言と lock は整合させて管理する。lock を更新する操作と、設定を編集する操作は別。
プラグインの一般的な導入・更新動作は Neovim の `vim.pack` に従い、このリポジトリに別のプラグイン管理器はない。

<a id="treesitter"></a>
## 構文解析

| 項目 | 仕様 |
|---|---|
| 対象 | init の install に渡すパーサ一覧 |
| 取得対象の版 | nvim-treesitter の取得リビジョンに従う |
| 起動イベント | FileType |
| 構文表示 | `pcall(vim.treesitter.start, args.buf)` |
| インデント | start が成功したとき、対象バッファの indentexpr を nvim-treesitter の関数へ設定 |
| LSP との関係 | 別の機能。パーサ導入だけでサーバーを導入・起動しない |

対象一覧は [init.lua](../../nvim/init.lua) にまとまっている。
取得・ビルドが必要なときは [ラッパーの補助ツール](#wrapper) を使う。

<a id="keys"></a>
## 個人設定で追加する検索キー

リーダーは Space、ローカルリーダーはカンマ。以下はノーマルモード。

| キー | 関数 | 目的 |
|---|---|---|
| `<Leader>ff` | `fzf.files` | ファイル |
| `<Leader>fw` | `fzf.live_grep` | 文字列 |
| `<Leader>fb` | `fzf.buffers` | 開いているバッファ |
| `<Leader>fo` | `fzf.oldfiles` | 履歴 |
| `<Leader>fh` | `fzf.helptags` | ヘルプ |

Neovim 本体やプラグインの標準キーすべての再定義ではない。
追加キーの宣言は init の `vim.keymap.set` にある。

<a id="lsp"></a>
## 言語支援の登録条件と設定項目

| 段階 | 入力 | 出力・条件 |
|---|---|---|
| パッケージの提供 | [lsp.nix](../../packages/lsp.nix) | 言語別の `lsp-*` 出力 |
| 環境への選択 | init の filetype 対応表 | 接続ツールへ各出力のリストを渡す |
| 起動候補 | init のサーバー名一覧 | `vim.lsp.config[name]` を読む |
| 有効化 | 設定の `cmd[1]` | `vim.fn.executable` が 1 なら enable |
| バッファへの接続 | 各 Lua の filetypes・root_markers | 組み込み LSP の接続判定 |

サーバー設定は以下のフィールドを使う。

| フィールド | 意味 |
|---|---|
| `cmd` | コマンド名と引数。パッケージの導入処理ではない |
| `filetypes` | 対象バッファの種別 |
| `root_markers` | 解析ルートを探す目印 |
| `settings` | サーバーに渡す設定 |
| `init_options` | 初期化時に渡すオプション |

この init は専用の補完プラグイン、保存時整形、独自の診断キー一式を追加しない。
Neovim やサーバー自身の標準機能まで無効にするという意味ではない。

<a id="languages"></a>
## サーバーごとの起動仕様

実装：[nvim/lsp/](../../nvim/lsp/)。
下表の `--stdio` 等は cmd に含まれる引数。

| 設定名 | コマンド | filetypes | root_markers |
|---|---|---|---|
| basedpyright | `basedpyright-langserver --stdio` | python | pyproject.toml、setup.py、setup.cfg、requirements.txt、pyrightconfig.json、.git |
| lua_ls | `lua-language-server` | lua | .luarc.json、.luarc.jsonc、.stylua.toml、stylua.toml、.git |
| nixd | `nixd` | nix | flake.nix、.git |
| ts_ls | `typescript-language-server --stdio` | javascript、javascriptreact、typescript、typescriptreact | tsconfig.json、jsconfig.json、package.json、.git |
| gopls | `gopls` | go、gomod、gowork、gotmpl | go.work、go.mod、.git |
| clangd | `clangd --background-index` | c、cpp、objc、objcpp、cuda | compile_commands.json、compile_flags.txt、.clangd、.git |
| rust_analyzer | `rust-analyzer` | rust | Cargo.toml、rust-project.json、.git |
| bashls | `bash-language-server start` | sh、bash | .git |
| html | `vscode-html-language-server --stdio` | html | package.json、.git |
| cssls | `vscode-css-language-server --stdio` | css、scss、less | package.json、.git |
| jsonls | `vscode-json-language-server --stdio` | json、jsonc | .git |
| yamlls | `yaml-language-server --stdio` | yaml、yaml.docker-compose、yaml.gitlab | .git |
| taplo | `taplo lsp stdio` | toml | .taplo.toml、taplo.toml、.git |
| marksman | `marksman server` | markdown | .marksman.toml、.git |
| dockerls | `docker-langserver --stdio` | dockerfile | Dockerfile、.git |

追加の設定：

- basedpyright：autoSearchPaths、useLibraryCodeForTypes を有効にし、診断を openFilesOnly にする。
- lua_ls：telemetry を無効にする。
- nixd：整形コマンドを nixfmt にする。
- ts_ls：hostInfo を neovim にする。
- HTML / JSON：provideFormatter を有効にする。
- YAML：Red Hat telemetry を無効にする。

環境へ追加する出力の対応は init の別の表であり、filetypes の表をそのまま自動変換する処理ではない。
たとえば gopls の filetypes と、出力追加用の go / gomod の一覧は同一ではない。

<details>
<summary>言語別出力に何を入れ、何をプロジェクトへ任せる？</summary>

[lsp.nix](../../packages/lsp.nix) は各出力を buildEnv にする。
Python、Lua、Nix、TypeScript、Go、C、bash、Web、YAML、TOML、Markdown、Docker 用を定義する。
Nix には nixfmt、bash には shellcheck も含める。

Rust のサーバーはプロジェクト側のツールチェーンから使うため出力を設けない。
TypeScript の tsserver、eslint、gopls が呼ぶ go 等もプロジェクト側と整合させる。
C/C++ のコンパイラ・ヘッダー条件はコンパイル情報に従う。
汎用サーバーがあることを、プロジェクトのランタイムまで用意されたことと取り違えない。

</details>

<a id="wrapper"></a>
## 編集ラッパーの構築と探索範囲

実装：[packages/editor/default.nix](../../packages/editor/default.nix)。

| 項目 | 仕様 |
|---|---|
| 本体 | neovim-unwrapped を symlinkJoin |
| ラップ対象 | `$out/bin/nvim` |
| PATH | `makeWrapper` の `--suffix PATH` で補助ツールを末尾へ追加 |
| Git | vim.pack 用 |
| fzf、ripgrep、fd | 検索用 |
| tree-sitter、gcc | パーサの構築用 |
| curl、gnutar、gzip | 取得・展開用 |
| 優先順位 | 元の PATH のコマンドが先 |
| 子プロセス | 追加後の PATH を継承。内蔵ターミナルにも見える |
| ホスト全体 | このラッパーから起動しないプロセスの PATH を変更しない |

ラッパーを変更したら、パッケージの再構築と、利用中のエディタ・開発環境への適用が必要。

<a id="state"></a>
## 設定・lock・実体を戻すときの境界

| 対象 | 戻すもの |
|---|---|
| 操作設定 | nvim/ の設定 |
| 依存の選択 | プラグインの lock |
| 導入済み実体 | lock と整合するプラグインのチェックアウト等 |
| 生成物 | 対応するパーサやキャッシュ。必要なら再構築 |
| 可変データ | プラグインのデータ等。設定の revert だけでは復旧しない |

具体的な復旧の入口は [SETUP](../../SETUP.md#recovery)。
