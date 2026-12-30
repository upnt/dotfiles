{
  description = "upnt's dotfiles";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  };

  outputs =
    { nixpkgs, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      # NixOS 以外（Debian 系 / WSL / macOS）で `nix profile` から入れる共通パッケージ
      packages = forAllSystems (pkgs: {
        default = pkgs.buildEnv {
          name = "dotfiles-common";
          paths = import ./packages/common.nix pkgs ++ import ./packages/fonts.nix pkgs;
        };
      });

      # NixOS: `sudo nixos-rebuild switch --flake .#<hostname>`
      nixosConfigurations = {
        nixos = nixpkgs.lib.nixosSystem {
          modules = [ ./nixos/hosts/nixos/configuration.nix ];
        };
      };

      # TODO: darwinConfigurations（nix-darwin）
    };
}
