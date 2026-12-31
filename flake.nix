{
  description = "upnt's dotfiles";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    # NixOS 以外向けの同じ版のチャンネル（macOS で使う。26.05 までの nixpkgs-YY.MM-darwin にあたる）
    nixpkgs-darwin.url = "github:NixOS/nixpkgs/nixpkgs-26.11";

    # Neovim の設定。Nix では使わず、版（flake.lock）を固定するためだけに置く。
    # chezmoi がこの版のアーカイブを ~/.config/nvim に置く（home/.chezmoiexternal.toml.tmpl）。
    nvim-config = {
      url = "github:upnt/nvim-myastro";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-darwin,
      ...
    }:
    let
      inherit (nixpkgs) lib;
      linuxSystems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      darwinSystems = [
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      pkgsFor =
        system:
        import (if lib.elem system darwinSystems then nixpkgs-darwin else nixpkgs) {
          inherit system;
          config.allowUnfree = true; # claude-code
        };
      forAllSystems = f: lib.genAttrs (linuxSystems ++ darwinSystems) (system: f (pkgsFor system));

      # NixOS のホスト。名前がホスト名になり、nixos/hosts/<名前>/ を読み込む。
      # user はインストール時に作成したユーザー（マシンごとに違ってよい）。
      hosts = {
        workstation.user = {
          name = "shunsuke";
          fullName = "Shunsuke Tsukiyama";
        };
      };
      mkHost =
        name:
        { user }:
        lib.nixosSystem {
          specialArgs = { inherit user; };
          modules = [
            ./nixos/hosts/${name}
            { networking.hostName = name; }
          ];
        };
    in
    {
      # NixOS 以外（他の Linux / WSL / macOS）で `nix profile add` して使う共通パッケージ
      packages = forAllSystems (pkgs: {
        default = pkgs.buildEnv {
          name = "dotfiles-common";
          paths =
            import ./packages/common.nix pkgs
            ++ import ./packages/fonts.nix pkgs
            ++ [ (import ./packages/shell-plugins.nix pkgs) ];
        };
      });

      # NixOS: `sudo nixos-rebuild switch --flake .`（ホスト名で自動的に選ばれる）
      nixosConfigurations = lib.mapAttrs mkHost hosts;

      # `nix flake check` で全ホストをビルドする
      checks.x86_64-linux = lib.mapAttrs (
        _: host: host.config.system.build.toplevel
      ) self.nixosConfigurations;

      # TODO: darwinConfigurations（nix-darwin）
    };
}
