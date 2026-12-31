# zsh / tmux のプラグインと alacritty のテーマ。版は flake.lock で固定される。
# share/dotfiles 以下に決まった名前で並べ、chezmoi の設定ファイルからはそこを参照する
# （home/.chezmoitemplates/nix-share）。
# NixOS では systemPackages（/run/current-system/sw）、それ以外では `nix profile`（~/.nix-profile）に入る。
pkgs:
let
  inherit (pkgs) tmuxPlugins;
in
pkgs.runCommand "dotfiles-shell-plugins" { } ''
  d=$out/share/dotfiles
  mkdir -p $d/zsh $d/tmux

  ln -s ${pkgs.pure-prompt}/share/zsh/site-functions $d/zsh/pure
  ln -s ${pkgs.zsh-completions}/share/zsh/site-functions $d/zsh/completions
  ln -s ${pkgs.zsh-autosuggestions}/share/zsh-autosuggestions $d/zsh/autosuggestions
  ln -s ${pkgs.zsh-fast-syntax-highlighting}/share/zsh/plugins/fast-syntax-highlighting $d/zsh/fast-syntax-highlighting

  # 各プラグインは自分の置き場所から補助スクリプトを読むので、ディレクトリごと置く
  ln -s ${tmuxPlugins.sensible}/share/tmux-plugins/sensible $d/tmux/sensible
  ln -s ${tmuxPlugins.yank}/share/tmux-plugins/yank $d/tmux/yank
  ln -s ${tmuxPlugins.power-theme}/share/tmux-plugins/power $d/tmux/power

  ln -s ${pkgs.alacritty-theme}/share/alacritty-theme $d/alacritty-themes
''
