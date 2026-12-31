# unfree を許すパッケージの名前（lib.getName）。名前で指定し、ほかの unfree が紛れ込まないようにする。
# flake.nix（nix profile 用）と nixos/modules/base.nix の両方が使う。
[
  "claude-code" # packages/common.nix
  "google-chrome" # nixos/modules/desktop.nix
]
