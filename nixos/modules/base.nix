# すべての NixOS ホストで使う設定。
{
  config,
  lib,
  pkgs,
  ...
}:

let
  user = config.dotfiles.user;
in
{
  options.dotfiles.user = lib.mkOption {
    type = lib.types.str;
    default = "shunsuke";
    description = "メインのユーザー名（インストール時に同じ名前で作成しておく）";
  };

  config = {
    # Nix
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    nixpkgs.config.allowUnfree = true;

    # 全マシンをリポジトリの flake.lock に追従させる（手元での変更は次の実行で戻る）
    system.autoUpgrade = {
      enable = true;
      flake = "github:upnt/dotfiles";
      dates = "daily";
    };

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
    programs.zsh.enable = true;
    users.users.${user} = {
      isNormalUser = true;
      description = "Shunsuke Tsukiyama";
      shell = pkgs.zsh;
      extraGroups = [
        "networkmanager"
        "wheel"
      ];
    };

    # Packages（他の OS と共通の作業環境）
    environment.systemPackages = import ../../packages/common.nix pkgs ++ [ pkgs.claude-code ];
    fonts.packages = import ../../packages/fonts.nix pkgs;

    programs.vim = {
      enable = true;
      defaultEditor = true;
    };
  };
}
