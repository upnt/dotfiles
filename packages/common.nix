# Unix 系（NixOS / Debian 系 / WSL / macOS）で共通の CLI。フォントは fonts.nix。
# NixOS 以外では `nix profile` で、NixOS では systemPackages として入れる。
pkgs:
with pkgs;
[
  # シェル・端末（zsh はログインシェルとして OS 側が用意する）
  tmux
  fzf
  powershell

  # エディタ
  neovim

  # git
  git
  git-lfs
  gh
  ghq
  lazygit
  delta

  # 検索・表示
  ripgrep
  fd
  bat
  lsd
  tree
  jq

  # システム
  bottom
  gdu
  lazydocker
  lazysql
  curl
  wget
  zip
  unzip

  # dotfiles
  chezmoi

  # 自作のコマンド（packages/<名前>/）
  (callPackage ./tm { })

  # AI（unfree。flake.nix で allowUnfree にしている）
  claude-code

  # エディタ（nvim のプラグイン）用の暫定サポート。
  # エディタ主導の開発環境生成の機構ができたら見直す。
  tree-sitter
  nodejs
  python3
]
++ lib.optionals stdenv.hostPlatform.isLinux [
  xsel
  wl-clipboard # tmux の copy-command（Wayland）
  gcc
  gnumake
]
