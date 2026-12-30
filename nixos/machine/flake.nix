# 各マシンの /etc/nixos/flake.nix の雛形（bootstrap/setup.sh が @DOTFILES@ と @HOST@ を置き換えて置く）。
# マシン固有の設定は同じディレクトリの configuration.nix / hardware-configuration.nix に書く。
#   適用:   sudo nixos-rebuild switch
#   更新:   sudo nix flake update dotfiles --flake /etc/nixos
{
  inputs = {
    dotfiles.url = "@DOTFILES@";
    nixpkgs.follows = "dotfiles/nixpkgs";
  };

  outputs =
    { nixpkgs, dotfiles, ... }:
    {
      nixosConfigurations."@HOST@" = nixpkgs.lib.nixosSystem {
        modules = [
          dotfiles.nixosModules.default
          ./configuration.nix
        ];
      };
    };
}
