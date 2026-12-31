# メインの開発機。
{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/base.nix
    ../../modules/desktop.nix
  ];


  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10; # /boot があふれないように
  boot.loader.efi.canTouchEfiVariables = true;

  # このマシンのキーボードは英国配列
  services.xserver.xkb = {
    layout = "gb";
    variant = "";
  };
  console.keyMap = "uk";

  # インストールした時点の版。変更しない。
  system.stateVersion = "26.11";
}
