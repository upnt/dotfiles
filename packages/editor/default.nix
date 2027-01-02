# エディタの層（docs/design.md）。Neovim と、Neovim 自身が使う道具をまとめる。
# ホストでも使い、将来はプロジェクトのコンテナにマウントして使う。
# 道具は PATH の後ろに足す。コンテナに同じ道具があればそちらが優先され、
# Neovim の中のターミナルで動かすビルドなどがプロジェクトのツールチェーンを使えるようにする。
{
  lib,
  symlinkJoin,
  makeWrapper,
  neovim-unwrapped,
  git,
  fzf,
  ripgrep,
  fd,
  tree-sitter,
  gcc,
  curl,
  gnutar,
  gzip,
}:

symlinkJoin {
  name = "editor";
  paths = [ neovim-unwrapped ];
  nativeBuildInputs = [ makeWrapper ];
  postBuild = ''
    wrapProgram $out/bin/nvim --suffix PATH : ${
      lib.makeBinPath [
        git # vim.pack
        fzf # fzf-lua
        ripgrep
        fd
        tree-sitter # nvim-treesitter がパーサをビルドする
        gcc
        curl # nvim-treesitter がパーサのソースを取得する
        gnutar
        gzip
      ]
    }
  '';
  inherit (neovim-unwrapped) meta;
}
