{
  description = "upnt's dotfiles";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  };

  outputs =
    { self, nixpkgs, ... }:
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

      # NixOS: 各マシンの /etc/nixos/flake.nix から読み込む（雛形は nixos/machine/flake.nix）
      nixosModules.default = ./nixos;

      # モジュールがビルドできるかを、ダミーのマシン設定で確かめる（`nix flake check`）
      checks.x86_64-linux.nixos =
        (nixpkgs.lib.nixosSystem {
          modules = [
            self.nixosModules.default
            {
              nixpkgs.hostPlatform = "x86_64-linux";
              boot.loader.systemd-boot.enable = true;
              fileSystems."/" = {
                device = "/dev/disk/by-label/nixos";
                fsType = "ext4";
              };
              system.stateVersion = "26.11";
            }
          ];
        }).config.system.build.toplevel;

      # TODO: darwinConfigurations（nix-darwin）
    };
}
