# ホスト "nixos" の設定。`sudo nixos-rebuild switch --flake .#nixos` で適用する。
{ pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "nixos";
  networking.networkmanager.enable = true;

  # Nix
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nixpkgs.config.allowUnfree = true;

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
  i18n.inputMethod = {
    enable = true;
    type = "ibus";
    ibus.engines = with pkgs.ibus-engines; [ mozc ];
  };

  # Desktop (GNOME)
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;
  services.xserver.xkb = {
    layout = "gb";
    variant = "";
  };
  console.keyMap = "uk";

  # Printing
  services.printing.enable = true;

  # Sound (PipeWire)
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Containers（開発環境は Docker で用意する）
  # rootless のみ（root で動くデーモンや docker グループは使わない）
  virtualisation.docker.rootless = {
    enable = true;
    setSocketVariable = true; # DOCKER_HOST をユーザーのソケットに向ける
  };

  # User
  users.users."shunsuke" = {
    isNormalUser = true;
    description = "Shunsuke Tsukiyama";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };

  # Shell（ログインシェルにするには users.users.<name>.shell も設定する）
  programs.zsh.enable = true;

  # Packages
  programs.firefox.enable = true;
  programs.vim = {
    enable = true;
    defaultEditor = true;
  };

  environment.systemPackages =
    import ../../../packages/common.nix pkgs
    ++ (with pkgs; [
      # GUI
      google-chrome
      alacritty

      claude-code
    ]);

  fonts.packages = import ../../../packages/fonts.nix pkgs;

  # This option defines the first version of NixOS you have installed on this particular machine.
  # Do NOT change this value. See `man configuration.nix` or
  # https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.11";
}
