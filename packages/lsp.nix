# 言語サーバー（docs/design.md）。言語ごとの出力 lsp-<言語> として提供し、ホストには入れない。
# プロジェクトのツールチェーンと版を合わせるものはプロジェクトのイメージから使うので、ここには無い:
# rust-analyzer（rustc と合わせる）、TypeScript の tsserver（node_modules の typescript）、
# eslint（node_modules）、gopls が呼ぶ go。
pkgs:
let
  lsp =
    name: paths:
    pkgs.buildEnv {
      name = "lsp-${name}";
      inherit paths;
    };
in
{
  lsp-python = lsp "python" [ pkgs.basedpyright ];
  lsp-lua = lsp "lua" [ pkgs.lua-language-server ];
  lsp-nix = lsp "nix" [
    pkgs.nixd
    pkgs.nixfmt
  ];
  lsp-typescript = lsp "typescript" [ pkgs.typescript-language-server ];
  lsp-go = lsp "go" [ pkgs.gopls ];
  lsp-c = lsp "c" [ pkgs.clang-tools ]; # clangd
  lsp-bash = lsp "bash" [
    pkgs.bash-language-server
    pkgs.shellcheck # bash-language-server が診断に使う
  ];
  lsp-web = lsp "web" [ pkgs.vscode-langservers-extracted ]; # HTML / CSS / JSON
  lsp-yaml = lsp "yaml" [ pkgs.yaml-language-server ];
  lsp-toml = lsp "toml" [ pkgs.taplo ];
  lsp-markdown = lsp "markdown" [ pkgs.marksman ];
  lsp-docker = lsp "docker" [ pkgs.dockerfile-language-server ];
}
