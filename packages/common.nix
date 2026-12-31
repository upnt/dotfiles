# Unix 系（NixOS / Debian 系 / WSL / macOS）で共通の CLI。フォントは fonts.nix。
# NixOS 以外では `nix profile` で、NixOS では systemPackages として入れる。
pkgs:
with pkgs;
[
  # シェル・端末（zsh はログインシェルとして OS 側が用意する）
  tmux
  fzf
  powershell

  # エディタ（packages/editor。Neovim と、Neovim が使う道具）
  (callPackage ./editor { })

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

  # AI（unfree。packages/unfree.nix で許可している）
  claude-code
]
++ lib.optionals stdenv.hostPlatform.isLinux [
  xsel
  wl-clipboard # tmux の copy-command（Wayland）
]
