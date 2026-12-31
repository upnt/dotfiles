# すべての NixOS ホストで使う設定。
{
  lib,
  pkgs,
  user,
  ...
}:

# user はホストごとに flake.nix の hosts から渡される（{ name, fullName }）。
# インストール時に同じ名前のユーザーを作成しておく。
{
  config = {
    # Nix
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    nixpkgs.config.allowUnfreePredicate =
      pkg: lib.elem (lib.getName pkg) (import ../../packages/unfree.nix);

    # 古い世代を消し、同じ内容のファイルをまとめる（ブートメニューの数はホストの boot.loader で制限する）
    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
    nix.optimise.automatic = true;

    # 自動更新はしない。flake.lock の更新は手動で実行するワークフローが PR を作り（.github/workflows/update-flake-lock.yml）、
    # マージ後に各マシンで `sudo nixos-rebuild switch --flake .` を実行して適用する。

    # Network
    networking.networkmanager.enable = true;

    # Locale
    time.timeZone = "Asia/Tokyo";
    i18n.defaultLocale = "ja_JP.UTF-8";
    i18n.extraLocaleSettings = {
      LC_ADDRESS = "ja_JP.UTF-8";
      LC_IDENTIFICATION = "ja_JP.UTF-8";
      LC_MEASUREMENT = "ja_JP.UTF-8";
      LC_MONETARY = "ja_JP.UTF-8";
      LC_NAME = "ja_JP.UTF-8";
      LC_NUMERIC = "ja_JP.UTF-8";
      LC_PAPER = "ja_JP.UTF-8";
      LC_TELEPHONE = "ja_JP.UTF-8";
      LC_TIME = "ja_JP.UTF-8";
    };

    # Containers（開発環境は Docker で用意する）
    # rootless のみ（root で動くデーモンや docker グループは使わない）
    virtualisation.docker.rootless = {
      enable = true;
      setSocketVariable = true; # DOCKER_HOST をユーザーのソケットに向ける
    };

    # User
    programs.zsh = {
      enable = true;
      # 補完とプロンプトは ~/.zshrc（chezmoi）で設定する。ここでも行うと compinit が二重に走る
      enableCompletion = false;
      promptInit = "";
    };
    users.users.${user.name} = {
      isNormalUser = true;
      description = user.fullName;
      shell = pkgs.zsh;
      extraGroups = [
        "networkmanager"
        "wheel"
      ];
    };

    # Packages（他の OS と共通の作業環境）
    environment.systemPackages = import ../../packages/common.nix pkgs ++ [
      (import ../../packages/shell-plugins.nix pkgs)
    ];
    environment.pathsToLink = [
      # shell-plugins.nix を /run/current-system/sw/share/dotfiles に出す
      "/share/dotfiles"
      # 各パッケージの zsh 補完。programs.zsh.enableCompletion = false だと NixOS はこれをリンクしない
      "/share/zsh"
    ];
    fonts.packages = import ../../packages/fonts.nix pkgs;

    # エディタは他の OS と同じく Neovim（packages/common.nix）
    environment.variables.EDITOR = "nvim";

    # Neovim の Mason が入れる LSP やフォーマッタ（clangd, lua-language-server, stylua など）は
    # 一般的な Linux 向けにビルドされたバイナリで、NixOS ではそのままでは動かない
    programs.nix-ld.enable = true;
  };
}
