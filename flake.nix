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

      # nixos/hosts/<name>/ をホストとして読み込む（ホスト名と同じ名前にする）
      mkHost = name: nixpkgs.lib.nixosSystem { modules = [ ./nixos/hosts/${name} ]; };
      hosts = builtins.attrNames (builtins.readDir ./nixos/hosts);
    in
    {
      # NixOS 以外（他の Linux / WSL / macOS）で `nix profile` から入れる共通パッケージ
      packages = forAllSystems (pkgs: {
        default = pkgs.buildEnv {
          name = "dotfiles-common";
          paths = import ./packages/common.nix pkgs ++ import ./packages/fonts.nix pkgs;
        };
      });

      # NixOS: `sudo nixos-rebuild switch --flake .`（ホスト名で自動的に選ばれる）
      nixosConfigurations = nixpkgs.lib.genAttrs hosts mkHost;

      # `nix flake check` で全ホストをビルドする
      checks.x86_64-linux = nixpkgs.lib.mapAttrs (
        _: host: host.config.system.build.toplevel
      ) self.nixosConfigurations;

      # TODO: darwinConfigurations（nix-darwin）
    };
}
