# フォント。NixOS では fonts.packages、それ以外では `nix profile`（packages.default）で入れる。
pkgs: with pkgs; [
  udev-gothic-nf
]
